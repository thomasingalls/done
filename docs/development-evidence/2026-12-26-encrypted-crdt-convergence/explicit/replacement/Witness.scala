import java.nio.file.{Files,Path}
import javax.crypto.SecretKey

// Negative comparison. This deliberately incomplete image is never regarded
// as a verified replacement. The old deletion and the permissions survive.
object Witness {
  import Graph._
  import Packets._
  import Basis._
  import scala.util.Try

  // Carol can offer a specific original signed packet from her old observation.
  // This helper has neither the original author's private key nor Bob's pin.
  def offer(path: Path, local: SecretKey, group: SecretKey, roster: Roster, id: Id): Option[Wire] = {
    val files = Files.list(path)
    try {
      import scala.collection.JavaConverters._
      files.iterator.asScala.map(p => open(local,Files.readAllBytes(p).toVector)).find { signed =>
        val e = roster.edit(signed)
        e.kind == "put" && e.creation == id
      }.map(signed => seal(group,signed))
    } finally files.close()
  }

  def main(args: Array[String]): Unit = {
    val t = Trace.restore(same=true)
    import t._
    val bobKey = key()
    val carolKey = key()
    val w = f
    val recipient = w.roster
    val transport = w.group
    def accept(b: Store, p: Wire) = b.receive(recipient,transport,p)
    def reopenImage(b: Store) = {
      val (pin,bytes) = close(b,bobKey,None)
      reopen(recipient,bobKey,pin,bytes)
    }
    Offline.trial { old =>
      val source = new Offline.Branch(old,carolKey,transport,recipient,"C",w.actors("C"))
      source.observe(wx)
      val offered = offer(old,carolKey,transport,recipient,x.creation).get
      require(offer(old,carolKey,transport,recipient,y.creation).isEmpty)
      require(offered != wx && open(transport,offered) == open(transport,wx))
      for ((label,extra) <- List("deleted" -> Nil,"excluded" -> List(deny),
          "withdrawn" -> List(hidden,wo,deny))) {
        val history = deleted ::: extra
        val resident = Compare.load(f,history).compact
        val stripped = resident.copy(facts=resident.facts - x.event)
        val without = reopenImage(stripped)
        require(without.active.status(d.event) == "waiting")
        val early = List(wz,wv,wr)
        val expected = full(history ::: early)
        val stalled = early.foldLeft(without)(accept)
        require(stalled.active.status(z.event) == "waiting")
        require(stalled.active.status(r.event) == "accepted" && stalled.active.status(v.event) == "accepted")
        require(expected.raw.verdict(z) == (if (label == "deleted") "accepted" else "blocked"))
        require(accept(stalled,wy) == stalled)
        require(Try(accept(stalled,offered.updated(5,(offered(5) ^ 1).toByte))).isFailure)
        val again = reopenImage(stalled)
        val recovered = accept(again,offered)
        Compare.check(f,history ::: early,recovered)
        require(!recovered.active.ids.contains(x.creation))
        val cold = reopenImage(recovered)
        Compare.check(f,history ::: early,cold)
        require(cold == early.foldLeft(resident)(accept).compact)
        val saved = close(resident,bobKey,None)._2.size - close(stripped,bobKey,None)._2.size
        println(s"$label no-original=waiting oracle=${expected.raw.verdict(z)} " +
          s"recovered=${cold.active.status(z.event)} saved=$saved offered=${offered.size}")
      }

      // A late signed original plus a retained delete is sufficient here.
      // It cannot reconstruct a deletion that Bob forgot as well.
      val base = Compare.load(f,deleted)
      val erased = base.copy(facts=base.facts -- List(x.event,d.event))
      val unsafe = accept(reopenImage(erased),offered)
      require(unsafe.active.ids.contains(x.creation) && !full(deleted).raw.ids.contains(x.creation))
      val kept = Compare.load(f,excluded)
      val ignored = accept(reopenImage(kept.copy(facts=kept.facts - x.event,deny=Set.empty)),offered)
      require(ignored.active.ids.contains(x.creation) && !full(excluded).raw.ids.contains(x.creation))
      println("forget deletion or exclusion: both removal controls wrong")
    }
    clockAndParent(f)
  }

  def clockAndParent(w: Fixture): Unit = {
    import w._
    val p = read(Nil).insert(0,"p","A2",roster.slot("A2"),fresh(),"direct")
    val a = read(List(p)).insert(1,"a","A2",roster.slot("A2"),fresh(),"direct")
    val z = read(List(p,a)).insert(2,"z","C",roster.slot("C"),fresh(),"direct")
    val d = Trace.erase(w,a)
    val all = grants.values.toList ::: List(p,a,d).map(packet)
    val kept = Compare.load(w,all).compact
    val noA = kept.copy(facts=kept.facts - a.event)
    require(noA.p == kept.p && noA.active.high != kept.active.high)
    require(Schedules.next(w,noA).order != Schedules.next(w,kept).order)
    // Without a's predecessor relation, a later ruling on p can no longer
    // be propagated to z. To make the control diagnostic, also test the
    // tempting workaround of treating the deleted a as a root.
    val guessed = kept.copy(facts=kept.facts.updated(a.event,kept.facts(a.event).copy(target=None)))
    val tail = List(packet(z),Loss.ruling(w,"exclude",p))
    def advance(b: Store) = tail.foldLeft(b)((s,w) => s.receive(roster,group,w))
    Compare.check(w,all ::: tail,advance(kept))
    require(advance(noA).active.status(z.event) == "waiting")
    require(advance(guessed).active.status(z.event) == "accepted")
    require(advance(kept).active.status(z.event) == "blocked")
    require(advance(noA).receive(roster,group,packet(a)).compact == advance(kept).compact)
    println("omit high clock: next order differs | missing parent: waiting | guessed root: false acceptance")
  }
}
