import java.security.KeyPair
import scala.util.Try

object Fields {
  import Graph._
  import Packets._
  import Agreement._

  final class Group(field: String, val authority: KeyPair, roster: Roster,
                    grants: List[String], val v: Proof.Verifier) {
    val seats = Vector.fill(4)(pair())
    val pin = Parent(field,digest(fresh()),roster,grants,seats.map(_.getPublic),v.fingerprint)
    val members = seats.indices.map(i => new Witness(pin,i,seats(i),key(),v)).toVector
    val transit = key()
    val next = key()
    val invite = Invitation(pin,tag(transit),fresh(),tag(next))
    def offer(rows: List[String], request: Invitation = invite): Offer =
      Offer(request,sign(authority,request.body),rows,pin.check(rows,v).claim)
    def register(rows: List[String], ids: List[Int]): List[Signature] = {
      val acks = ids.map(i => members(i).remember(rows))
      require(quorum(pin,hold(pin,rows),acks))
      acks
    }
    def signature(i: Int, o: Offer) = Signature(i,sign(seats(i),vote(o)))
  }

  final class Trial(val w: Scenario.World, val verifier: Proof.Verifier) {
    val before = w.unknown :+ w.x.statement
    def p() = new Group("P",w.f.owner,w.roster,w.rights,verifier)
  }
  def run(dir: String)(body: Trial => Unit): Unit =
    Scenario.using(dir) { (w,v) => body(new Trial(w,v)) }
}

object Votes {
  import Agreement._
  import Packets._
  def main(args: Array[String]): Unit = Fields.run(args(0)) { t =>
    import t._
    val g = p()
    val o = g.offer(before)
    val good = g.offer(w.deleted)
    val seats = g.members
    val index = List(0,1,2)
    val old = seats.head.snapshot
    require(seats.forall(_.ready(o)))
    val acks = g.register(w.deleted,index)
    require(!quorum(g.pin,vote(good),acks))
    require(!quorum(g.pin,hold(g.pin,before),acks))
    // A real restore after registering the deletion. One credential
    // returns with the same key and an authentic image from before d.
    seats.head.restoreForTest(old)
    val possible = seats.indices.filter(i => seats(i).ready(o)).toList
    require(possible == List(0,3))
    require(propose(seats,o).isEmpty)
    require(Try(seats(1).close(o)).isFailure) // recheck after preflight
    val stale = possible.map(i => seats(i).close(o))
    require(!quorum(g.pin,vote(o),stale ++ stale))
    val staleAgain = seats.head.close(o)
    require(!quorum(g.pin,vote(o),staleAgain :: stale))
    require(Try(seats(3).remember(w.deleted)).isFailure)
    require(Try(seats(3).close(good)).isFailure)
    require(!quorum(g.pin,vote(good),stale))
    // Two honest witnesses still have the deletion. This instance
    // deliberately spends the other two votes on the stale cut.
    val split = seats.indices.filter(i => seats(i).ready(good)).toList
    require(split == List(1,2) && propose(seats,good).isEmpty)
    println("restored=1 stale votes=2/4 blocked, direct split=2+2 stalled")
    val h = p()
    val valid = h.offer(w.deleted)
    val signed = propose(h.members.take(3),valid)
    require(quorum(h.pin,vote(valid),signed))
    require(quorum(h.pin,vote(valid),propose(h.members.take(3),valid.copy(rows=w.deleted.reverse))))
    val changed = h.offer(w.deleted,h.invite.copy(challenge=fresh()))
    require(!quorum(h.pin,vote(changed),signed))
    require(!h.members.head.ready(changed))
    require(!quorum(h.pin,vote(h.offer(before)),signed))
    require(!quorum(g.pin,vote(valid),signed))
    require(!quorum(h.pin,vote(valid),signed.head :: signed.head :: signed.tail.take(1)))
    require(Try(h.pin.copy(voters=Vector.fill(4)(h.pin.voters.head))).isFailure)
    require(!h.members.last.ready(valid.copy(claim=o.claim)))
    require(!h.members.last.ready(valid.copy(grant=sign(w.f.actors("B"),valid.invite.body))))
    require(!h.members.last.ready(valid.copy(rows=w.deleted :+ w.q.statement)))
    require(Try(h.offer(w.unknown :+ w.d.statement)).isFailure)
    println("vote binding=ok single-use slot=ok stale preflight rechecked late registration refused")
  }
}
