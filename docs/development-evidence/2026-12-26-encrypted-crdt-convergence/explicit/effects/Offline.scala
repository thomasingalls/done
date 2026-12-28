import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import java.nio.file.{Files, Path, StandardOpenOption}
import java.security.KeyPair
import javax.crypto.SecretKey

object Offline {
  import Graph._
  import Packets._

  // A finite disconnected branch. The origin may explore text with an
  // outstanding permission fact locally. Reader.view never takes this path.
  final class Branch(dir: Path, local: SecretKey, group: SecretKey, roster: Roster,
                     actor: String, signer: KeyPair) {
    private def paths = {
      val stream = Files.list(dir)
      try {
        import scala.collection.JavaConverters._
        stream.iterator.asScala.toList.sortBy(_.getFileName.toString)
      } finally stream.close()
    }
    private def retain(signed: String): Unit = {
      roster.edit(signed)
      val file = dir.resolve(stamp(paths.length.toLong))
      val channel = FileChannel.open(file,StandardOpenOption.CREATE_NEW,StandardOpenOption.WRITE)
      try {
        val data = ByteBuffer.wrap(seal(local,signed).toArray)
        while (data.hasRemaining) channel.write(data)
        channel.force(true)
      } finally channel.close()
    }
    private def journal = paths.map(p => open(local,Files.readAllBytes(p).toVector))
    def observe(packet: Wire): Unit = retain(open(group,packet))
    def original = journal.map(roster.edit)
    def preview(field: String) = read(original,field)
    def typeAt(i: Int, c: String, mode: String, field: String = "P"): Edit = {
      val e = preview(field).insert(i,c,actor,roster.slot(actor),fresh(),mode,field)
      retain(sign(signer,e.body))
      e
    }
    // A reconnect drains all self-authored shared entries, including retries.
    // No separate selection or release. Observed peers are not forwarded.
    def outbox = journal.filter(s => roster.edit(s).author == actor).map(s => seal(group,s))
  }

  def trial(body: Path => Unit): Unit = {
    val dir = Files.createTempDirectory("effects-")
    try body(dir) finally {
      val files = Files.list(dir)
      try files.forEach(p => Files.delete(p)) finally files.close()
      Files.delete(dir)
    }
  }

  def main(args: Array[String]): Unit = {
    for (mode <- Three.claims; allowed <- List(true,false)) trial { dir =>
      val w = new Fixture(allowed)
      import w._
      val local = key()
      def reopen = new Branch(dir,local,group,roster,"C",actors("C"))
      val x = read(Nil).insert(0,"x","A2",roster.slot("A2"),fresh(),mode)
      val wx = packet(x)
      val carol = reopen
      carol.observe(wx)
      val z = carol.typeAt(1,"z",mode)
      val r = carol.typeAt(0,"r",mode)
      require(carol.preview("P").text == "rxz")
      val outgoing @ List(wz,wr) = reopen.outbox
      val cg = grants("C")
      val ag = grants("A2")
      // Bob gets literally one edit. No Alice credential decision, z or x.
      val first = bob(List(cg,wr))
      val direct = mode == "direct"
      require(first.retained == List(r))
      require(first.view().text == (if (direct) "r" else ""))
      require(first.view().verdict(r) == (if (direct) "accepted" else "waiting"))
      if (direct) require(r.target.isEmpty && r.preds.isEmpty)
      val partial = bob(List(cg,wr,wz,wx)).view()
      require(partial.verdict(x) == "unproved" && partial.verdict(z) == "waiting")
      require(partial.text == first.view().text)
      val expected = if (allowed) "rxz" else first.view().text
      val finalPackets = List(wx,wz,wr,ag)
      val reference = bob(cg :: finalPackets).view()
      require(reference.text == expected)
      require(reference.verdict(x) == (if (allowed) "accepted" else "denied"))
      require(reference.verdict(z) == (if (allowed) "accepted" else "blocked"))
      require(reference.verdict(r) == (if (allowed || direct) "accepted" else "blocked"))
      val retry = reopen.outbox
      require(outgoing.zip(retry).forall { case (a,b) => a != b && open(group,a) == open(group,b) })
      var schedules = 0
      for (perm <- finalPackets.permutations) {
        val sink = bob(List(cg))
        perm.foreach { wire =>
          require(sink.receive(wire))
          val v = sink.view()
          if (!allowed) require(v.text == "" || (direct && v.text == "r"))
          if (direct && sink.retained.contains(r)) require(v.verdict(r) == "accepted")
        }
        retry.foreach(w => require(sink.receive(w)))
        val end = sink.view()
        require(end.rows == reference.rows && end.heads == reference.heads && end.status == reference.status)
        schedules += 1
      }
      require(schedules == 24 && reopen.original == List(x,z,r) && reopen.preview("P").text == "rxz")
      println(s"$mode allowX=$allowed early=${first.view().verdict(r)} x=${reference.verdict(x)} " +
        s"z=${reference.verdict(z)} r=${reference.verdict(r)} text=[${reference.text}] orders=$schedules")
    }
  }
}
