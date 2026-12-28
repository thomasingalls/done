import java.util.Base64
import javax.crypto.SecretKey
import javax.crypto.spec.SecretKeySpec
import scala.util.Try

object Limits {
  import Agreement._
  import Packets._
  import Access._
  import JoinFields._

  // Dana can retain the actual capability even if the UI rejects
  // a substituted snapshot. No cache or privileged old key is used.
  def kept(request: Request, pkg: Package): SecretKey = {
    val raw = open(request.channel,pkg.capability).split("\n",-1)(2)
    new SecretKeySpec(Base64.getDecoder.decode(raw),"AES")
  }

  def main(args: Array[String]): Unit = Fields.run(args(0)) { t =>
    import t._
    val lost = image(t,before)
    val updated = image(t,w.deleted)
    val author = new Proof.Author(args(0))
    val reader = new Proof.Verifier(args(0))
    try {
      // The real delete exists but an isolated writer has no promises,
      // or the promises and restore fault fall outside the bound.
      for ((n,rollbacks) <- List((0,0),(2,1),(3,2))) {
        val g = p()
        val copies = g.members.map(_.snapshot)
        val acks = (0 until n).toList.map(i => g.members(i).remember(w.deleted))
        val effective = quorum(g.pin,hold(g.pin,w.deleted),acks)
        require(effective == (n == 3))
        (0 until rollbacks).foreach(i => g.members(i).restoreForTest(copies(i)))
        val o = g.offer(before)
        val signatures = propose(g.members,o)
        val pkg = release(request(g),g.next,lost,o,signatures,verifier)
        val dana = receive(request(g),pkg,reader)
        require(dana.display._1.exists(_.contains("x")))
        val live = dana.live(None)
        val late = live.outgoing(w.d.statement,None)
        val end = live.accept(late)
        require(end.state.claim == updated.claim && end.display._1.contains("y"))
        require(Join.restore(kept(request(g),pkg),pkg.snapshot).openings(w.x.header.event).letter == "x")
        if (n == 0) {
          val other = new Other(t,author)
          require(other.exercise(reader).display._2.sorted == "cdq")
        }
        println(s"acks=$n restored=$rollbacks receipt=$effective x=disclosed final=deleted old disclosure=readable")
      }

      // Negative control. A discarded proposal is encrypted too soon.
      // Even if its release is refused, assume the relay kept the bytes.
      val g = p()
      g.register(w.deleted,List(0,1,2))
      val stageKey = key()
      val premature = lost.save(stageKey)
      val reused = lost.save(g.next)
      val o = g.offer(w.deleted)
      val votes = propose(g.members,o)
      val good = release(request(g),g.next,updated,o,votes,verifier)
      val delivered = kept(request(g),good)
      require(Try(Join.restore(delivered,premature)).isFailure)
      require(receive(request(g),good,reader).display._1.contains("y"))
      // The same old, rejected plaintext, this time staged with the
      // eventual good key. The later key handoff exposes its opening.
      require(Try(receive(request(g),good.copy(snapshot=reused),reader)).isFailure)
      require(Join.restore(delivered,reused).openings(w.x.header.event).letter == "x")
      println("reused staging key=leaked despite receiver refusal isolated key=unreadable")

      // Registration covers more than one type of restriction.
      require(Try(g.offer(w.withdrawn)).isFailure) // the old combined fixture also carries Q
      val onlyWithdrawal = before ::: List(w.owner.statement,w.hide)
      for (rows <- List(w.excluded,onlyWithdrawal)) {
        val h = p()
        h.register(rows,List(1,2,3))
        val stale = h.offer(before,request(h).invite(key()))
        require(propose(h.members,stale).isEmpty)
        val fixed = h.offer(rows,request(h).invite(h.next))
        val votes = propose(h.members,fixed)
        val imageNow = image(t,rows)
        val joined = receive(request(h),release(request(h),h.next,imageNow,fixed,votes,verifier),reader)
        require(joined.state.visible.forall(_.event != w.x.header.event))
        require(joined.display._1.isDefined == (rows == w.excluded))
        require(Try(joined.live(None).outgoing(w.x.statement,w.x.opening)).isFailure)
        w.reference(rows,joined.state)
      }
      println("covered exclusion and withdrawal=preserved stale release and hidden resend=refused")
    } finally { author.close(); reader.close() }
  }
}
