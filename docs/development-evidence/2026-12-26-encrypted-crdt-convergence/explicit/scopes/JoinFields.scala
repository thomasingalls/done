import java.security.KeyPair
import scala.util.Try

object JoinFields {
  import Graph._
  import Packets._
  import Agreement._
  import Access._
  import Fields._

  def request(g: Group) = Request(g.pin,g.invite.challenge,g.transit)
  def image(t: Trial, rows: List[String]) = {
    val old = Join.oldPackets(t.w,rows)
    val wrapping = key()
    val sealedRows = Join.replace(t.w.roster,t.w.f.group,old,t.verifier).save(wrapping)
    Join.restore(wrapping,sealedRows)
  }

  // Q belongs to a separately provisioned scope. The closed roster
  // pins the proposed writer key. Only the grant gives D write access.
  final class Other(t: Trial, author: Proof.Author) {
    val root = pair()
    val carol = pair()
    val dana = pair()
    val roster = Roster(root.getPublic,Map("C" -> carol.getPublic,"D" -> dana.getPublic))
    def right(a: String) = sign(root,Cert(a,roster.slot(a),"Q").body)
    val before = List(right("C"))
    val g = new Group("Q",root,roster,before,t.verifier)
    val epoch = key()
    def put(state: View, who: String, credential: KeyPair, value: String) =
      Facts.author(state.insert(state.ids.size,value,who,roster.slot(who),fresh(),"direct","Q"),
        credential,author)
    val q = put(read(Nil,"Q"),"C",carol,"q")
    val rows = before :+ q.statement
    val original = List(seal(epoch,before.head + "\n"),
      seal(epoch,q.statement + "\n" + Join.encode(q.opening.get)))
    val saved = Join.replace(roster,epoch,original,t.verifier)
    val proposal = g.offer(rows)
    val votes = propose(g.members.tail,proposal)
    val grant = right("D")
    val pkg = release(request(g),g.next,saved,proposal,votes,t.verifier)

    // Complete while P has no certificate. No calls to either committee
    // inside the journal or in the exchange of user edits.
    def exercise(reader: Proof.Verifier): Live = {
      val start = receive(request(g),pkg,reader)
      require(start.display._2 == "q")
      require(Try(start.live(None)).isFailure)
      require(Try(start.live(Some(t.w.rights.head))).isFailure)
      val current = start.live(Some(grant))
      val peer = receive(request(g),pkg,t.verifier).live(Some(grant))
      val fromC = put(peer.state.q,"C",carol,"c")
      val fromD = put(current.state.q,"D",dana,"d")
      val branch = key()
      var end = current
      Offline.trial { path =>
        Return.retain(path,branch,0,fromD)
        val List((signed,o)) = Return.load(path,branch)
        require(signed == fromD.statement && o == fromD.opening.get)
        val d = current.outgoing(signed,Some(o))
        val c = peer.outgoing(fromC.statement,fromC.opening)
        val offline = current.accept(d)
        require(offline.display._2 == "qd")
        val reopened = receive(request(g),pkg,reader).live(Some(grant))
        val List((again,letter)) = Return.load(path,branch)
        val retry = reopened.outgoing(again,Some(letter))
        require(d != retry)
        end = reopened.accept(retry).accept(c)
        val remote = peer.accept(c).accept(d).accept(retry)
        require(end.display == remote.display && end.state.claim == remote.state.claim)
        require(end.display._2.sorted == "cdq" && end.display._2.startsWith("q"))
        require(Try(end.accept(d.updated(0,(d.head ^ 1).toByte))).isFailure)
        require(Try(end.outgoing(t.w.z.statement,t.w.z.opening)).isFailure)
        require(Try(open(epoch,d)).isFailure)
        require(Try(open(epoch,pkg.snapshot)).isFailure)
      }
      end
    }
  }

  def exercise(t: Trial, author: Proof.Author, reader: Proof.Verifier, split: Boolean): Unit = {
    import t._
    val g = p()
    val first = g.members.head
    val old = first.snapshot
    g.register(w.deleted,List(0,1,2))
    first.restoreForTest(old)
    val stale = g.offer(before)
    val reduced = image(t,before)
    // Blind discloser, with all the old openings including the one a
    // hidden deletion would forbid. The gate must stop it before sending.
    require(reduced.openings.contains(w.x.header.event))
    val weak = if (split) List(0,3).map(i => g.members(i).close(stale))
               else propose(g.members,stale)
    require(Try(release(request(g),g.next,reduced,stale,weak,verifier)).isFailure)

    val other = new Other(t,author)
    val qLive = other.exercise(reader)
    val kept = qLive.state.claim
    require(Try(receive(request(g),other.pkg,reader)).isFailure)
    require(Try(receive(request(other.g).copy(challenge=fresh()),other.pkg,reader)).isFailure)
    require(Try(release(request(g),g.next,reduced,stale,other.votes,verifier)).isFailure)

    // Discard the refused attempt's key even though nothing was sent.
    val approvedKey = key()
    val fixed = g.offer(w.deleted,request(g).invite(approvedKey))
    val votes = propose(g.members,fixed)
    val now = image(t,w.deleted.reverse)
    if (split) {
      require(votes.isEmpty && Try(release(request(g),approvedKey,now,fixed,votes,verifier)).isFailure)
      println("P split=still blocked Q=read,offline edit,reopen,exchange,converged")
    } else {
      require(quorum(g.pin,vote(fixed),votes))
      require(Try(release(request(g),approvedKey,reduced,fixed,votes,verifier)).isFailure)
      val pkg = release(request(g),approvedKey,now,fixed,votes,verifier)
      require(Try(open(other.g.next,pkg.snapshot)).isFailure)
      require(Try(open(g.next,pkg.snapshot)).isFailure)
      require(Try(open(other.g.transit,pkg.capability)).isFailure)
      require(Try(open(w.f.group,pkg.snapshot)).isFailure)
      require(!open(approvedKey,pkg.snapshot).contains(w.x.opening.get.salt))
      // Give a faulty sender a complete new key and a broken proposal.
      // Independently check the grant, exact inventory and actual openings.
      for (bad <- List(reduced.copy(openings=Map.empty),now.copy(claim=reduced.claim),
          now.copy(openings=Map.empty))) {
        require(Try(receive(request(g),pkg.copy(snapshot=bad.save(approvedKey)),reader)).isFailure)
      }
      val initial = receive(request(g),pkg,reader)
      require(initial.display._1.contains("y"))
      val live = initial.live(None)
      val carol = receive(request(g),pkg,verifier).live(None)
      val late = w.late.map(a => carol.outgoing(a.statement,a.opening))
      val result = late.foldLeft(live)((s,a) => s.accept(a))
      val again = (late.reverse ::: late).foldLeft(carol)((s,a) => s.accept(a))
      require(result.state.claim == again.state.claim && result.display == again.display)
      require(result.state.p.verdict(w.z.header) == "accepted")
      require(result.state.p.rows.exists(r => r._1 == w.x.header.creation && r._2._2))
      require(result.state.events(w.z.header.event).target.contains(w.x.header.creation))
      require(result.state.p.ids.contains(w.y.header.creation))
      w.reference(w.deleted ::: w.late.map(_.statement),result.state)
      require(Try(qLive.accept(late.head)).isFailure && qLive.state.claim == kept)
      println("P preflight=blocked Q=read,offline edit,reopen,exchange,converged P healed=deleted x,late z accepted")
    }
  }

  def main(args: Array[String]): Unit = Fields.run(args(0)) { t =>
    val author = new Proof.Author(args(0))
    val reader = new Proof.Verifier(args(0))
    try {
      exercise(t,author,reader,split=false)
      exercise(t,author,reader,split=true)
    } finally { author.close(); reader.close() }
  }
}
