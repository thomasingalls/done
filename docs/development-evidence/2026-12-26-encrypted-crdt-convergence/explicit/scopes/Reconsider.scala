import scala.util.Try

object Reconsider {
  import Agreement._
  import Access._
  import JoinFields._
  import Packets._

  def main(args: Array[String]): Unit = Fields.run(args(0)) { t =>
    import t._
    val ids = List(0,1,2,3)
    val author = new Proof.Author(args(0))
    val reader = new Proof.Verifier(args(0))
    try {
      val current = image(t,w.deleted)
      val old = image(t,before)
      var changes = 0
      var runs = 0
      var splits = 0
      for (registration <- ids.combinations(3); faulty <- -1 to 3) {
        val g = p()
        val seats = g.members
        val initial = seats.map(_.snapshot)
        val acks = g.register(w.deleted,registration)
        if (faulty >= 0) seats(faulty).restoreForTest(initial(faulty))
        val stale = g.offer(before)
        // Give every stale voter the chance to lock itself out first.
        val willing = ids.filter(i => seats(i).ready(stale))
        val staleVotes = willing.map(i => seats(i).close(stale))
        require(staleVotes.size < 3)
        require(Try(release(request(g),g.next,old,stale,staleVotes,verifier)).isFailure)
        val healthy = ids.filterNot(_ == faulty)
        val nextKey = key()
        val next = g.offer(w.deleted,request(g).invite(nextKey))
        // The faulty position can disappear permanently.
        val lost = healthy.filter(willing.contains)
        if (lost.nonEmpty) {
          require(propose(healthy.map(seats),next).isEmpty == (healthy.size - lost.size < 3))
        }
        if (staleVotes.size == 2) splits += 1
        val votes = healthy.map { i =>
          val voter = seats(i)
          if (willing.contains(i)) {
            require(!voter.ready(next))
            val saved = voter.snapshot
            require(Try(voter.reconsider(next,w.deleted,acks.take(2))).isFailure)
            require(Try(voter.reconsider(next,w.deleted,acks.take(2) :+ acks.head)).isFailure)
            require(Try(voter.reconsider(next,before,acks)).isFailure)
            require(Try(voter.reconsider(stale,w.deleted,acks)).isFailure)
            require(Try(voter.reconsider(next.copy(claim=old.claim),w.deleted,acks)).isFailure)
            require(voter.snapshot == saved)
            // Model a reload of this latest image immediately before changing the vote.
            voter.restoreForTest(saved)
            val fixed = voter.reconsider(next,w.deleted,acks)
            require(!voter.ready(stale))
            require(Try(voter.remember(w.deleted)).isFailure)
            require(Try(voter.reconsider(stale,w.deleted,acks)).isFailure)
            changes += 1
            fixed
          } else voter.close(next)
        }
        require(quorum(g.pin,vote(next),votes))
        require(!quorum(g.pin,vote(stale),votes ++ staleVotes))
        val pkg = release(request(g),nextKey,current,next,votes,verifier)
        val delivered = receive(request(g),pkg,reader)
        require(!open(nextKey,pkg.snapshot).contains(w.x.opening.get.salt))
        require(delivered.display._1.contains("y"))
        val live = delivered.live(None)
        val authorSide = receive(request(g),pkg,verifier).live(None)
        val end = live.accept(authorSide.outgoing(w.z.statement,w.z.opening))
        require(end.state.p.verdict(w.z.header) == "accepted")
        require(end.state.p.rows.exists(r => r._1 == w.x.header.creation && r._2._2))
        w.reference(w.deleted :+ w.z.statement,end.state)
        runs += 1
      }
      require(runs == 20 && splits == 12 && changes == 16)
      println(s"repaired=$runs/20 two stale votes=$splits honest vote changes=$changes late z=accepted")
      // One integrated split with active Q. No new vote or key in Q.
      val g = p()
      val prior = g.members(0).snapshot
      val receipt = g.register(w.deleted,List(0,1,2))
      g.members(0).restoreForTest(prior)
      val stale = g.offer(before)
      List(0,3).foreach(i => g.members(i).close(stale))
      val other = new Other(t,author)
      val q = other.exercise(reader)
      val earlier = q.state.claim
      val k = key()
      val fixed = g.offer(w.deleted,request(g).invite(k))
      val first = List(1,2).map(i => g.members(i).close(fixed))
      require(!quorum(g.pin,vote(fixed),first))
      val repair = g.members(3).reconsider(fixed,w.deleted,receipt)
      val pkg = release(request(g),k,current,fixed,first :+ repair,verifier)
      require(receive(request(g),pkg,reader).display._1.contains("y"))
      val last = other.put(q.state.q,"D",other.dana,"e")
      val more = q.accept(q.outgoing(last.statement,last.opening))
      require(q.state.claim == earlier && more.display._2 == q.display._2 + "e")
      println("Q wrote before and after P repair, same Q epoch")
      // An authentic receipt that both proposals contain cannot disqualify
      // either. The operator must not interpret a timeout as a release.
      val h = p()
      val valid = h.register(w.deleted,List(0,1,2))
      val one = h.offer(w.deleted)
      val two = h.offer(w.deleted,request(h).invite(key()))
      val left = ids.take(2).map(i => h.members(i).close(one))
      val right = ids.drop(2).map(i => h.members(i).close(two))
      require(h.members.take(2).forall(m => Try(m.reconsider(two,w.deleted,valid)).isFailure))
      require(h.members.drop(2).forall(m => Try(m.reconsider(one,w.deleted,valid)).isFailure))
      require(!quorum(h.pin,vote(one),left ++ right) && !quorum(h.pin,vote(two),left ++ right))
      require(Try(g.members(3).reconsider(fixed,w.deleted,valid)).isFailure)
      println("two complete competing grants=stalled, unrelated or already covered receipt=no switch")
    } finally { author.close(); reader.close() }
  }
}
