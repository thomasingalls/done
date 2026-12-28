import scala.util.Try

object Isolation {
  import Graph._
  import Packets._
  import Join._
  import Return._

  // Finite transport. Never accept a missing value as a complete display.
  // Out-of-order values can be retried after more facts arrive. Return
  // rejected packets to the test transport, never turn them into evidence.
  def receive(start: Replica, incoming: List[Batch]): (Replica,List[Batch]) = {
    var view = start
    val retry = incoming.filter { packet =>
      Try(view.deliver(packet)).fold(_ => true, good => { view = good; false })
    }
    (view,retry)
  }
  def single(b: Batch) = b.facts.map(row => Batch(List(row),Nil)) :::
    b.values.map(value => Batch(Nil,List(value)))

  def main(args: Array[String]): Unit = Scenario.using(args(0)) { (w,verifier) =>
    import w._
    Offline.trial { dir =>
      val local = key()
      List(x,z,r,y,v).zipWithIndex.foreach { case (i,n) => retain(dir,local,n,i) }
      val s = start(roster,verifier)
      val old = oldPackets(w,deleted)
      val observed = replace(roster,f.group,old,verifier)
      val bob = replace(roster,f.group,old.reverse,verifier).propose(s.key)
      val witness = evidence(s,observed.rows,f.owner,f.actors("A1"))
      val release = disclose(s,observed,bob,witness,verifier)
      val session = new Dana(s,verifier).join(bob,witness,release)
      val initial = Replica(s,session.input,session.openings,verifier)
      val out = new Reconnect(dir,local,s,verifier).drain(session)
      val complete = initial.deliver(out)
      val zId = z.header.event
      val six = single(out)
      require(six.size == 6)
      val noZ = six.filterNot(_.values.exists(p => open(s.key,p).contains(zId)))
      require(noZ.size == 5)
      val damaged = Batch(List(seal(s.key,z.statement.takeWhile(_ != '#'))),Nil)
      val (partial,rejected) = receive(initial,damaged :: noZ)
      require(rejected == List(damaged))
      require(partial.state.claim == complete.state.claim && Try(partial.display).isFailure)
      require(partial.slots.collect { case (id,None) => id } == List(zId))
      require(partial.slots.toMap.apply(r.header.event).contains("r"))
      require(partial.slots.toMap.apply(v.header.event).contains("v"))
      val recovered = receive(partial,six.diff(noZ))
      require(recovered._2.isEmpty && recovered._1.display == complete.display)
      // Exercise all rotations and their reversals. A value may precede
      // its header. Each retry follows new facts, with no user decision.
      val schedules = six.indices.toList.flatMap { i =>
        val parts = six.drop(i) ::: six.take(i)
        List(parts,parts.reverse)
      }
      for (order <- schedules) {
        val (mid,early) = receive(initial,order)
        val (end,left) = receive(mid,early)
        require(left.isEmpty && end.state.claim == complete.state.claim && end.display == complete.display)
      }
      // A late restriction removes its descendants' openings as well.
      // No previously accepted fact is forgotten on a replay of old input.
      val restricted = complete.deliver(Batch(List(seal(s.key,deny)),Nil))
      require(restricted.state.p.verdict(z.header) == "blocked" && !restricted.openings.contains(zId))
      val (replayed,ignored) = receive(restricted,six ::: single(Batch(bob.facts,Nil)))
      require(ignored == six.diff(noZ) && replayed.state.claim == restricted.state.claim)
      require(replayed.display == restricted.display && replayed.openings.contains(r.header.event))
      reference((deleted ::: late.map(_.statement)) :+ deny,replayed.state)
      println("packet schedules=" + schedules.size + " damaged=isolated missing=one-gap unrelated=shown replay=stable")
    }
    val a = new Proof.Author(args(0))
    try {
      val restricted = new Scenario.World(Trace.restore(allowX=false),a)
      val rows = restricted.deleted ::: restricted.late.map(_.statement)
      val state = restricted.inspect(rows,verifier)
      restricted.reference(rows,state)
      require(state.p.verdict(restricted.x.header) == "denied")
      require(state.p.verdict(restricted.z.header) == "blocked")
      require(state.visible.map(_.event) == List(restricted.r.header.event))
      println("A2 signed outside grant=denied exact descendant=blocked independent r=visible")
    } finally a.close()
  }
}
