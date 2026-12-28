import java.security.{KeyPair,PublicKey}
import javax.crypto.SecretKey
import scala.util.Try

// One change from a pinned, independently provisioned parent per field.
// The committee certifies a set of signed statements. Readers still derive
// the result. No quorum in the local editing or ordinary replication path.
object Agreement {
  import Graph._
  import Packets._
  import Proof._

  def name(pk: PublicKey) = digest(hex(pk.getEncoded))
  def tag(k: SecretKey) = digest(hex(k.getEncoded))
  def names(rows: List[String]) = rows.map(digest).toSet

  case class Parent(field: String, previous: String, roster: Roster,
                    grants: List[String], voters: Vector[PublicKey], proofKey: String) {
    require(Set("P","Q")(field) && previous.matches("[a-f0-9]{64}"))
    require(voters.size == 4 && voters.map(name).distinct.size == 4)
    require(grants.map(roster.cert).map(_.actor).distinct.size == grants.size)
    require(!grants.map(roster.cert).exists(_.actor == "D"))
    val id = digest(List("parent1","book",field,previous,name(roster.root),
      roster.authors.keys.toList.sorted.map(roster.slot).mkString(","),
      Join.inventory(grants),voters.map(name).mkString(","),proofKey).mkString("|"))
    def check(rows: List[String], v: Verifier, live: Boolean = false): Facts.State = {
      require(proofKey == v.fingerprint)
      val state = Facts.review(rows,roster,v)
      val before = grants.map(roster.cert).map(c => c.actor -> c.fields).toMap
      val after = if (live && field == "Q") before + ("D" -> "Q") else before
      require(state.rights == after && grants.forall(rows.contains))
      require(state.events.values.forall(_.field == field))
      if (field == "Q") require(state.denied.isEmpty && state.withdrawn.isEmpty)
      if (!live) {
        // Closed inputs at the initial boundary. No undisclosed parent may
        // change a delivered slot when it arrives. Deferred work stays local.
        require(state.events.values.forall(e => e.target.forall(t =>
          state.events.values.exists(a => a.kind == "put" && a.creation == t))))
        require((state.p.status.values ++ state.q.status.values).forall(x =>
          Set("accepted","denied","blocked")(x)))
        require(state.denied.forall(id => state.events.get(id).exists(_.kind == "put")))
        require(state.confirmed == state.withdrawn)
      }
      state
    }
  }

  // This recipient capability is an independently provisioned channel.
  // Never send the new field key over it before a grant is checked.
  case class Invitation(parent: Parent, channel: String, challenge: String, newKey: String) {
    require(List(channel,newKey).forall(_.matches("[a-f0-9]{64}")) && challenge.matches("[a-f0-9]{32}"))
    val role = if (parent.field == "P") "read" else "edit"
    val body = List("member1",parent.id,"2","Dana",role,channel,challenge,newKey).mkString("|")
  }
  case class Offer(invite: Invitation, grant: String, rows: List[String], claim: String) {
    val boundary = digest(List("cut2",invite.body,Join.inventory(rows),digest(claim)).mkString("|"))
    def checked(pin: Parent, v: Verifier): Facts.State = {
      require(pin.id == invite.parent.id)
      require(verify(pin.roster.root,grant) == invite.body)
      val state = pin.check(rows,v)
      require(state.claim == claim)
      state
    }
  }
  def hold(parent: Parent, rows: List[String]) =
    "retain1|" + parent.id + "|" + Join.inventory(rows)
  def vote(o: Offer) = "close1|" + o.boundary

  case class Signature(index: Int, signed: String)
  def quorum(parent: Parent, msg: String, votes: List[Signature]): Boolean =
    votes.collect { case Signature(i,s) if Try(verify(parent.voters(i),s) == msg).getOrElse(false) => i }
      .distinct.length >= 3

  // Model an atomic, serialized store per witness. The encrypted state
  // is reopened for each request. Keeping the latest image across restore
  // is an explicit assumption. Restoring an old image is a fault control.
  final class Witness(pin: Parent, index: Int, pair: KeyPair, local: SecretKey, v: Verifier) {
    require(pair.getPublic == pin.voters(index))
    private def serialize(floor: Set[String], decided: Option[String]) = seal(local,
      List(pin.id,index.toString,decided.getOrElse(""),floor.toList.sorted.mkString(",")).mkString("|"))
    private var image = serialize(Set.empty,None)
    def snapshot: Wire = synchronized { image }
    private def read(bytes: Wire): (Set[String],Option[String]) = {
      val Array(scope,pos,done,items) = open(local,bytes).split("[|]",-1)
      require(scope == pin.id && pos == index.toString)
      (items.split(",").filter(_.nonEmpty).toSet,Option(done).filter(_.nonEmpty))
    }
    def restoreForTest(bytes: Wire): Unit = synchronized { read(bytes); image = bytes }
    def remember(rows: List[String]): Signature = synchronized {
      pin.check(rows,v)
      val (floor,done) = read(image)
      require(done.isEmpty,"parent already closed")
      image = serialize(floor ++ names(rows),None)
      Signature(index,sign(pair,hold(pin,rows)))
    }
    private def eligible(o: Offer): Unit = {
      o.checked(pin,v)
      val (floor,done) = read(image)
      require(floor.subsetOf(names(o.rows)),"missing acknowledged rows")
      require(done.forall(_ == o.boundary),"already voted for a different cut")
    }
    def ready(o: Offer): Boolean = synchronized { Try(eligible(o)).isSuccess }
    def close(o: Offer): Signature = synchronized {
      eligible(o)
      record(o)
    }

    // The stored set after any vote is exactly the signed inventory.
    // A prior receipt missing from that set proves the earlier grant
    // cannot have three votes. Never re-open registration for this parent.
    def reconsider(o: Offer, registered: List[String], receipt: List[Signature]): Signature = synchronized {
      val (previous,decided) = read(image)
      require(decided.isDefined,"no earlier vote")
      pin.check(registered,v)
      require(quorum(pin,hold(pin,registered),receipt),"unproved registration")
      val required = names(registered)
      require(!required.subsetOf(previous),"earlier grant still possible")
      o.checked(pin,v)
      require((previous ++ required).subsetOf(names(o.rows)),"lost evidence")
      record(o)
    }
    private def record(o: Offer): Signature = {
      image = serialize(names(o.rows),Some(o.boundary))
      Signature(index,sign(pair,vote(o)))
    }
  }

  // Honest driver convenience only. Safety must hold even when a relay
  // skips preflight, sends to a subset or delays the votes.
  def propose(available: Seq[Witness], offer: Offer): List[Signature] = {
    val ready = available.filter(_.ready(offer))
    if (ready.size < 3) Nil
    else ready.flatMap(w => Try(w.close(offer)).toOption).toList
  }
}
