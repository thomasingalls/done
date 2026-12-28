import scala.util.Try

object Split {
  import Join._
  import Packets._

  def main(args: Array[String]): Unit = Scenario.using(args(0)) { (w,verifier) =>
    import w._
    val before = unknown :+ x.statement
    def history(rows: List[String]) = replace(roster,f.group,oldPackets(w,rows),verifier)
    val common = history(before)
    val s = start(roster,verifier)
    val p = common.propose(s.key)
    val e = evidence(s,common.rows,f.owner,f.actors("A1"))
    val dana = new Dana(s,verifier)
    // All material delivered before the decision is byte-for-byte identical
    // in the two worlds. The following run deliberately exercises the
    // failure of absolute secrecy in the world with an unseen deletion.
    val opened = disclose(s,common,p,e,verifier)
    val prefix = dana.join(p,e,opened)
    val observed = Return.Replica(s,prefix.input,prefix.openings,verifier)
    val xId = x.header.event
    require(observed.slots.toMap.apply(xId).contains("x"))
    val other = history(deleted)
    require(!other.openings.contains(xId))
    require(inspect(deleted,verifier).p.verdict(d.header) == "accepted")
    // Once A1 knows, neither an authentic older report nor a new
    // report covering d permits release from the old proposal.
    require(Try(disclose(s,other,p,e,verifier)).isFailure)
    val reported = evidence(s,other.rows,f.owner,f.actors("A1"))
    require(Try(dana.check(p,reported)).isFailure)
    val after = observed.deliver(Return.Batch(List(seal(s.key,d.statement)),Nil))
    require(after.state.claim == other.claim && !after.openings.contains(xId))
    require(after.display == inspect(deleted,verifier).display(other.openings,verifier))
    // Earlier ciphertext is still readable under the very same capability.
    val again = dana.join(p,e,opened)
    require(again.openings(xId).letter == "x")
    // The global inventory policy also refuses a benign split about
    // an unrelated field. This cost follows from our chosen comparison.
    val plusQ = history(before :+ q.statement)
    require(plusQ.openings(xId) == common.openings(xId))
    require(Try(disclose(s,plusQ,p,e,verifier)).isFailure)
    println("blind release=x covered omission=refused after sync=deleted previous disclosure=readable unrelated Q split=refused")
  }
}
