import java.security.KeyPair

// Protocol fragment for Dana. No legacy history, grants by implication,
// precomputed graph verdicts or old-epoch keys in the input to review().
object Facts {
  import Graph._
  import Packets._
  import Proof._

  // The RGA carries a constant unit, never the clear letter. The nonce
  // position holds the commitment. This is a new domain at authoring.
  def context(e: Edit) = "00" + digest("typed-letter-1|" + e.copy(nonce="slot").body).take(62)
  def author(e: Edit, signer: KeyPair, prover: Author): Issued = {
    require(e.claim == "direct")
    val template = e.copy(letter = if (e.kind == "put") "a" else "",nonce="slot")
    if (e.kind == "del") {
      val d = template.copy(nonce=fresh())
      Issued(d,sign(signer,"typed1|" + d.body),None)
    } else {
      val (pub,o) = prover.create(context(template),e.letter)
      val header = template.copy(nonce=pub.commitment)
      val msg = sign(signer,"typed1|" + header.body)
      Issued(header,msg + "#" + pub.proof,Some(o))
    }
  }
  case class Issued(header: Edit, statement: String, opening: Option[Opening])

  private def inspect(raw: String, roster: Roster, verifier: Verifier): Edit = {
    val parts = raw.split("#",-1)
    val actor = parts.head.split("[|]",6)(4)
    val Array("typed1","effects1","book",field,by,slot,n,op,clock,c,t,ps,"direct","-1") =
      verify(roster.authors(actor),parts.head).split("[|]",-1)
    require(Set("P","Q")(field) && by == actor && roster.slot(by) == slot)
    val target = if (t.isEmpty) None else {
      val Array(i,h) = t.split(":",-1)
      Some((i,h))
    }
    val e = Edit("book",field,by,slot,n,op,BigInt(clock),c,target,
      if (ps.isEmpty) Nil else ps.split(",").toList,"direct",-1)
    require("typed1|" + e.body == parts.head.takeWhile(_ != '~'))
    require(e.preds == e.target.toList.map(_._2))
    if (op == "put") {
      require(c == "a" && parts.length == 2 && n.matches("[0-9a-f]{64}"))
      require(verifier.valid(context(e),Public(n,parts(1))),"unproved letter")
    } else require(parts.length == 1 && n.matches("[0-9a-f]{32}"))
    e
  }

  // A canonical public description of the proposed cut. Compare every
  // decision, not just the visible rendering. No letter or salt in this part.
  case class State(events: Map[String,Edit], rights: Map[String,String],
                   denied: Set[String], withdrawn: Set[String]) {
    private def evaluate(field: String, deny: Set[String]) =
      read(events.values.toList.sortBy(_.event),field,e => rights.get(e.author) match {
        case None => "unproved"
        case Some(g) if !g.contains(field) || (deny(e.event) && e.kind == "put") => "denied"
        case _ => "eligible"
      })
    lazy val history = evaluate("P",Set.empty)
    lazy val p = evaluate("P",denied)
    lazy val q = evaluate("Q",Set.empty)
    lazy val confirmed = withdrawn.filter(id => events.get(id).exists(e =>
      e.author == "A1" && history.status.get(id).contains("accepted")))
    lazy val visible = {
      val byId = events.values.filter(_.kind == "put").map(e => e.creation -> e).toMap
      val primary = if (withdrawn.nonEmpty) Nil else p.ids.map(byId)
      primary ::: q.ids.map(byId)
    }
    private def render(v: View) = List(
      v.rows.map { case (id,(_,dead)) => ref(id) + ":" + dead }.mkString(","),
      v.status.toList.sorted.map { case (id,s) => id + ":" + s }.mkString(","),
      v.heads.mkString(",")).mkString("|")
    def claim = List("snapshot1",render(history),render(p),render(q),
      denied.toList.sorted.mkString(","),withdrawn.toList.sorted.mkString(","),
      confirmed.toList.sorted.mkString(","),
      events.values.toList.sortBy(_.event).map(e => e.event + ":" +
        e.target.map(ref).getOrElse("root")).mkString(","),
      visible.map(_.event).mkString(",")).mkString("|")
    def checkOpening(id: String, o: Opening, verifier: Verifier): Unit = {
      val h = events(id)
      require(h.kind == "put" && o.letter.matches("[a-z]") && o.salt.matches("[0-9a-f]{64}"))
      require(verifier.matches(context(h),h.nonce,o),"opening mismatch")
    }
    def display(openings: Map[String,Opening], verifier: Verifier): (Option[String],String) = {
      require(visible.map(_.event).toSet == openings.keySet,"disclosure set")
      openings.foreach { case (id,o) => checkOpening(id,o,verifier) }
      def text(field: String) = visible.filter(_.field == field).map(e => openings(e.event).letter).mkString
      (if (withdrawn.nonEmpty) None else Some(text("P")),text("Q"))
    }
  }

  def review(rows: List[String], roster: Roster, verifier: Verifier): State = {
    var edits = Map.empty[String,Edit]
    var grants = Map.empty[String,String]
    var deny = Set.empty[String]
    var hide = Set.empty[String]
    rows.distinct.foreach { row =>
      if (row.startsWith("typed1|")) {
        val e = inspect(row,roster,verifier)
        require(edits.get(e.event).forall(_ == e))
        edits += e.event -> e
      } else if (row.startsWith("rights1|")) {
        val c = roster.cert(row)
        require(grants.get(c.actor).forall(_ == c.fields))
        grants += c.actor -> c.fields
      } else {
        val Array("policy1","book",a,"P",action,event) =
          verify(roster.authors("A1"),row).split("[|]",-1)
        require(a == roster.slot("A1") && event.matches("[0-9a-f]{64}"))
        action match {
          case "withdraw" => hide += event
          case "exclude" => deny += event
          case _ => throw new IllegalArgumentException("bad ruling")
        }
      }
    }
    State(edits,grants,deny,hide)
  }
}
