import java.nio.file.{Files,Path}
import java.nio.channels.FileChannel
import java.nio.ByteBuffer
import java.nio.file.StandardOpenOption
import javax.crypto.SecretKey
import scala.util.Try

object Return {
  import Graph._
  import Packets._
  import Proof._
  import Facts._
  import Join._

  // Offline inputs. The observer retains the earlier structural fact. New
  // signed work is journalled separately from every membership transition.
  def retain(dir: Path, local: SecretKey, index: Int, record: Issued): Unit = {
    val data = seal(local,record.statement + "\n" + encode(record.opening.get))
    val out = FileChannel.open(dir.resolve(index.toString),StandardOpenOption.CREATE_NEW,StandardOpenOption.WRITE)
    try {
      val b = ByteBuffer.wrap(data.toArray)
      while (b.hasRemaining) out.write(b)
      out.force(true)
    } finally out.close()
  }
  def load(dir: Path, local: SecretKey): List[(String,Opening)] = {
    val stream = Files.list(dir)
    try {
      import scala.collection.JavaConverters._
      stream.iterator.asScala.toList.sortBy(_.getFileName.toString.toInt).map { file =>
        val Array(s,o) = open(local,Files.readAllBytes(file).toVector).split("\n",-1)
        s -> decode(o)
      }
    } finally stream.close()
  }
  // Old observations can supply only signed headers. No method sends them
  // with their historical opening. Only new authored work is eligible here.
  case class Batch(facts: List[Wire], values: List[Wire])
  final class Reconnect(dir: Path, local: SecretKey, s: Start, v: Verifier) {
    private val saved = load(dir,local)
    private val mine = saved.filter { case (row,_) =>
      review(List(row),s.roster,v).events.values.head.author == "C"
    }
    def witness(id: Id): Option[Wire] = saved.collectFirst {
      case (row,_) if review(List(row),s.roster,v).events.values.head.creation == id => seal(s.key,row)
    }
    // Same independently checked join cut as Dana. This bounded fixture has
    // only C's three previously unpublished, authorized signed insertions.
    def drain(base: Session, extra: List[Wire] = Nil): Batch = {
      require(base.start == s)
      val structural = mine.map(_._1)
      val state = review((base.input ::: extra).map(open(s.key,_)) ::: structural,s.roster,v)
      val target = state.visible.map(_.event).toSet
      val values = mine.flatMap { case (row,o) =>
        val id = review(List(row),s.roster,v).events.keys.head
        state.checkOpening(id,o,v)
        if (target(id)) Some(seal(s.key,"late1|" + s.challenge + "|" + id + "|" + encode(o)))
        else None
      }
      Batch(extra ::: structural.map(seal(s.key,_)),values)
    }
  }

  // Immutable view. A failed parse or missing opening cannot overwrite a
  // successful receipt. A missing creation leaves its dependent unresolved.
  case class Replica(s: Start, input: List[Wire], openings: Map[String,Opening], verifier: Verifier) {
    lazy val state = review(input.map(open(s.key,_)),s.roster,verifier)
    def display = state.display(openings,verifier)
    // A structural slot can be ready before its letter. Preserve the gap
    // and exact identity. Only display() claims to have all visible text.
    def slots = state.visible.map(e => e.event -> openings.get(e.event).map(_.letter))
    def deliver(batch: Batch): Replica = {
      val union = (input ::: batch.facts).map(open(s.key,_)).distinct
      val next = review(union,s.roster,verifier)
      val additions = batch.values.map { packet =>
        val Array("late1",challenge,id,o) = open(s.key,packet).split("[|]",-1)
        require(challenge == s.challenge)
        val value = decode(o)
        next.checkOpening(id,value,verifier)
        id -> value
      }
      val allowed = next.visible.map(_.event).toSet
      require(additions.forall(a => allowed(a._1)))
      val keep = (openings ++ additions).filter(a => allowed(a._1))
      Replica(s,union.map(seal(s.key,_)),keep,verifier)
    }
  }

  def main(args: Array[String]): Unit = Scenario.using(args(0)) { (w,verifier) =>
    import w._
    Offline.trial { dir =>
      val local = key()
      // Only public material for x and y is used on return. Old openings
      // remain in the offline observation to catch accidental forwarding.
      List(x,z,r,y,v).zipWithIndex.foreach { case (i,n) => retain(dir,local,n,i) }
      val before = load(dir,local)
      require(before.map(_._2.letter).mkString == "xzryv")
      val cases = List("deleted" -> deleted,"excluded" -> excluded,
        "unknown" -> unknown,"withdrawn" -> withdrawn,
        "delayed" -> (unknown :+ d.statement))
      for ((label,rows) <- cases) {
        val old = oldPackets(w,rows)
        val bk = key()
        val saved = replace(roster,f.group,old,verifier).save(bk)
        val s = start(roster,verifier)
        val bob = restore(bk,saved).propose(s.key)
        val a = replace(roster,f.group,old.reverse,verifier)
        val attested = evidence(s,a.rows,f.owner,f.actors("A1"))
        val release = disclose(s,a,bob,attested,verifier)
        val initial = new Dana(s,verifier).join(bob,attested,release)
        val reader = Replica(s,initial.input,initial.openings,verifier)
        require(!reader.openings.contains(x.header.event))
        val carol = new Reconnect(dir,local,s,verifier)
        val batch = carol.drain(initial)
        val after = reader.deliver(batch)
        val outcome = after.state.p.verdict(z.header)
        require(outcome == (label match {
          case "deleted" => "accepted"
          case "unknown" | "delayed" => "waiting"
          case _ => "blocked"
        }))
        require(after.state.p.verdict(r.header) == "accepted" && after.state.p.verdict(v.header) == "accepted")
        require(after.state.p.ids.contains(y.header.creation))
        require(after.state.events(z.header.event).target.contains(x.header.creation))
        require(after.state.events(v.header.event).target.contains(y.header.creation))
        if (label == "withdrawn") require(after.display == ((None,"q")) && after.state.confirmed == Set(owner.header.event))
        else require(after.display._1.exists(_.startsWith("r")))
        val all = rows ::: late.map(_.statement)
        reference(all,after.state)
        val retry = new Reconnect(dir,local,s,verifier).drain(initial)
        val again = after.deliver(Batch(retry.facts.reverse,retry.values.reverse))
        require(retry.facts != batch.facts && again.state.claim == after.state.claim && again.display == after.display)
        require(load(dir,local) == before)
        // The entire post-rotation transcript intended for the new reader.
        def audit(extra: Batch): Unit = {
          val seen = (bob.facts ::: List(bob.claim,attested.grant,attested.observed) :::
            release.values ::: batch.facts ::: batch.values ::: extra.facts ::: extra.values)
          val clear = seen.map(open(s.key,_))
          for (record <- List(x,owner) ::: (if (label == "withdrawn") List(z,r,v,y) else Nil)) {
            require(!clear.exists(_.contains(record.opening.get.salt)))
          }
          require(!clear.contains(open(f.group,t.wx)))
          require(seen.forall(p => Try(open(f.group,p)).isFailure))
        }
        audit(retry)
        if (label == "delayed") {
          val hx = carol.witness(x.header.creation).get
          val wrong = carol.witness(y.header.creation).get
          require(after.deliver(carol.drain(initial,List(wrong))).state.p.verdict(z.header) == "waiting")
          val complete = carol.drain(initial,List(hx))
          val recovered = after.deliver(complete)
          require(recovered.state.p.verdict(z.header) == "accepted" && !recovered.openings.contains(x.header.event))
          require(recovered.state.p.rows.exists(row => row._1 == x.header.creation && row._2._2))
          reference(all :+ x.statement,recovered.state)
          audit(complete)
          println(s"restored header=${hx.size} bytes z=accepted x-opening=absent")
        }
        val printed = after.display._1.map(_.sorted).getOrElse("withheld")
        println(s"$label z=$outcome r=accepted P-letters=$printed Q=${after.display._2} offline=reopened")
      }
    }
  }
}
