import java.security.KeyPair
import javax.crypto.SecretKey
import scala.util.Try

object Join {
  import Graph._
  import Packets._
  import Facts._
  import Proof._

  // Out-of-band authenticated membership and provisioning are assumptions.
  // The key is fresh. It is not derived from the previous group key.
  case class Start(roster: Roster, epoch: Int, reader: String, challenge: String,
                   key: SecretKey, proofKey: String) {
    def request = List("reader1","book",digest("direct1|book|" +
      roster.authors.keys.toList.sorted.map(roster.slot).mkString("|")),epoch.toString,reader,
      "read",challenge,digest(hex(key.getEncoded)),proofKey).mkString("|")
  }
  def start(roster: Roster, verifier: Verifier) =
    Start(roster,2,"Dana",fresh(),key(),verifier.fingerprint)

  // Explicit set commitment. It binds the actual signed records, including
  // proofs. Order, delivery grouping and duplicate ciphertext do not matter.
  def inventory(rows: List[String]) = digest("cut1|" + rows.distinct.map(digest).sorted.mkString("|"))
  def encode(o: Opening): String = o.salt + ":" + o.letter
  def decode(s: String): Opening = {
    val Array(salt,value) = s.split(":",-1)
    Opening(salt,value)
  }

  // This is the old reader's input. No payload-bearing packets go to Dana.
  def oldPackets(w: Scenario.World, rows: List[String]): List[Wire] =
    rows.map { row =>
      val id = w.all.find(_.statement == row).flatMap(_.opening)
      seal(w.f.group,row + "\n" + id.map(encode).getOrElse(""))
    }

  // Stored on a previously informed device. No signer private keys needed.
  case class Replacement(rows: List[String], claim: String, openings: Map[String,Opening]) {
    def save(local: SecretKey): Wire = seal(local,
      (List(claim) ::: rows.map("f:" + _) ::: openings.toList.sortBy(_._1)
        .map { case (id,o) => "o:" + id + ":" + encode(o) }).mkString("\n"))
    def propose(epoch: SecretKey): Proposal =
      Proposal(rows.map(s => seal(epoch,s)),seal(epoch,claim))
  }
  def restore(local: SecretKey, bytes: Wire): Replacement = {
    val claim :: lines = open(local,bytes).split("\n",-1).toList
    val (facts,values) = lines.partition(_.startsWith("f:"))
    Replacement(facts.map(_.drop(2)),claim,values.map { line =>
      val Array("o",id,s) = line.split(":",3)
      id -> decode(s)
    }.toMap)
  }
  def replace(r: Roster, old: SecretKey, inputs: List[Wire], v: Verifier): Replacement = {
    val entries = inputs.map { w =>
      val Array(statement,o) = open(old,w).split("\n",-1)
      statement -> o
    }
    val rows = entries.map(_._1).distinct.sorted
    val view = review(rows,r,v)
    val values = entries.flatMap { case (signed,o) =>
      if (signed.startsWith("typed1|")) {
        val id = digest(signed.takeWhile(_ != '~').stripPrefix("typed1|"))
        if (view.events(id).kind == "put") {
          val value = decode(o)
          view.checkOpening(id,value,v)
          Some(id -> value)
        } else { require(o.isEmpty); None }
      } else { require(o.isEmpty); None }
    }.toMap
    require(values.keySet == view.events.values.filter(_.kind == "put").map(_.event).toSet)
    val permitted = view.visible.map(_.event).toSet
    Replacement(rows,view.claim,values.filter(p => permitted(p._1)))
  }

  // A proposal contains no openings. A1 reports only what it has seen.
  case class Proposal(facts: List[Wire], claim: Wire)
  case class Evidence(grant: Wire, observed: Wire)
  case class Disclosure(values: List[Wire])
  def witness(request: String, cut: String) = "seen1|" + digest(request) + "|" + cut
  def evidence(s: Start, known: List[String], membership: KeyPair, observer: KeyPair) =
    Evidence(seal(s.key,sign(membership,s.request)),
      seal(s.key,sign(observer,witness(s.request,inventory(known)))))

  // A separate existing reader supplies only already-authorized openings.
  // Bob's proposed decisions cannot select the letters that are released.
  def disclose(s: Start, observed: Replacement, offered: Proposal, e: Evidence, v: Verifier): Disclosure = {
    new Dana(s,v).check(offered,e)
    val cut = inventory(observed.rows)
    require(inventory(offered.facts.map(open(s.key,_))) == cut,"different inventory")
    val state = review(observed.rows,s.roster,v)
    require(open(s.key,offered.claim) == state.claim,"different derivation")
    state.display(observed.openings,v)
    Disclosure(state.visible.map(h =>
      seal(s.key,List("open1",s.challenge,cut,h.event,encode(observed.openings(h.event))).mkString("|"))))
  }

  // Dana's API has no path to a Fixture, old key, pin, author or legacy oracle.
  final class Dana(val s: Start, v: Verifier) {
    require(v.fingerprint == s.proofKey && s.epoch == 2 && s.reader == "Dana")
    def derive(p: Proposal): State = {
      val state = review(p.facts.map(open(s.key,_)),s.roster,v)
      require(state.claim == open(s.key,p.claim),"derivation")
      state
    }
    def check(p: Proposal, e: Evidence): State = {
      require(verify(s.roster.root,open(s.key,e.grant)) == s.request,"invitation")
      val cut = inventory(p.facts.map(open(s.key,_)))
      require(verify(s.roster.authors("A1"),open(s.key,e.observed)) == witness(s.request,cut),
        "observation")
      derive(p)
    }
    def join(p: Proposal, e: Evidence, disclosure: Disclosure): Session = {
      val state = check(p,e)
      val cut = inventory(p.facts.map(open(s.key,_)))
      val openings = disclosure.values.map { sealedValue =>
        val Array("open1",challenge,h,id,value) = open(s.key,sealedValue).split("[|]",-1)
        require(challenge == s.challenge && h == cut)
        id -> decode(value)
      }.toMap
      require(openings.size == disclosure.values.size)
      state.display(openings,v)
      new Session(s,p.facts,openings,v)
    }
  }

  // Construct a session only through the checks above. No service access.
  final class Session private[Join](s: Start, val input: List[Wire],
                                    val openings: Map[String,Opening], v: Verifier) {
    val start = s
    val state = review(input.map(open(s.key,_)),s.roster,v)
    def display = state.display(openings,v)
  }
}

object Faults {
  import Facts._
  import Join._
  import Packets._

  def main(args: Array[String]): Unit = Scenario.using(args(0)) { (w,verifier) =>
    import w._
    val s = start(roster,verifier)
    val dana = new Dana(s,verifier)
    def cert(rows: List[String]) = evidence(s,rows,f.owner,f.actors("A1"))
    def reader(rows: List[String]) = replace(roster,f.group,oldPackets(w,rows),verifier)
    // Re-sign the retargeted delete with its actual credential, giving
    // the proposer a *valid* alternate edit, not just malformed bytes.
    val rivalDelete = d.header.copy(target=Some(y.header.creation),preds=List(y.header.address))
    val retarget = sign(f.actors("B"),"typed1|" + rivalDelete.body)
    val cases = List(
      "drop-delete" -> (deleted,deleted.filterNot(_ == d.statement)),
      "drop-exclusion" -> (excluded,excluded.filterNot(_ == deny)),
      "drop-withdrawal" -> (withdrawn,withdrawn.filterNot(_ == hide)),
      "retarget" -> (deleted,deleted.filterNot(_ == d.statement) :+ retarget))
    cases.foreach { case (label,(rows,altered)) =>
      val old = oldPackets(w,rows)
      val local = key()
      val b = replace(roster,f.group,old,verifier)
      val image = b.save(local)
      val bob = restore(local,image)
      require(bob == b)
      val p = bob.propose(s.key)
      val witnessed = cert(rows)
      val independent = reader(rows)
      val visible = disclose(s,independent,p,witnessed,verifier)
      require(Try(disclose(s,independent,p,witnessed.copy(grant=seal(s.key,sign(f.actors("B"),s.request))),verifier)).isFailure)
      val ok = dana.join(p,witnessed,visible)
      require(ok.state.claim == b.claim)
      val falseState = inspect(altered,verifier)
      require(falseState.claim != b.claim)
      val faultyClaim = p.copy(claim=seal(s.key,falseState.claim))
      require(Try(dana.check(faultyClaim,witnessed)).isFailure)
      require(Try(disclose(s,independent,faultyClaim,witnessed,verifier)).isFailure)
      // No new openings are made for the incomplete view.
      val alternate = Proposal(altered.map(seal(s.key,_)),seal(s.key,falseState.claim))
      require(dana.derive(alternate).claim == falseState.claim)
      require(Try(dana.check(alternate,witnessed)).isFailure)
      require(Try(disclose(s,independent,alternate,witnessed,verifier)).isFailure)
      // Negative control. A fresh observer with the same blind spot
      // produces a transcript indistinguishable from an honest earlier cut.
      require(dana.check(alternate,cert(altered)).claim == falseState.claim)
      val stale = s.copy(challenge=fresh())
      require(Try(new Dana(stale,verifier).check(p,witnessed)).isFailure)
      val byBob = evidence(s,rows,f.owner,f.actors("B"))
      require(Try(dana.check(p,byBob)).isFailure)
      require(Try(open(f.group,p.claim)).isFailure && Try(open(s.key,old.head)).isFailure)
      println(s"$label claim-only=refused changed-set=refused blind-observer=undetected released=${visible.values.size}")
    }
  }
}
