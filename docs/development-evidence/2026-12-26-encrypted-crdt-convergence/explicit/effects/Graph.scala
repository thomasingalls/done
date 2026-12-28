import java.nio.charset.StandardCharsets.UTF_8
import java.security.MessageDigest

// Bounded adapter to the unmodified BFT_RGA.scala export. One field per run.
// Callers authenticate events before giving them to this module.
object Graph {
  import BFT_RGA.{Abs_fset, seta, fset, operation, Insert, Delete}
  type Id = (String, String)
  type Node = (fset[String], operation[String, String, BigInt])
  type Rows = List[(Id, (BigInt, Boolean))]
  def bytes(s: String) = s.getBytes(UTF_8)
  def hex(a: Array[Byte]) = {
    ("0" * (a.length * 2) + BigInt(1, a).toString(16)).takeRight(a.length * 2)
  }
  def digest(s: String) = hex(MessageDigest.getInstance("SHA-256").digest(bytes(s)))
  def finite[A](xs: List[A]): fset[A] = Abs_fset(seta(xs))
  def contents[A](s: fset[A]): List[A] = BFT_RGA.fset(s).asInstanceOf[seta[A]].a
  def ref(i: Id) = i._1 + ":" + i._2
  // Preserve the original 19-digit representation and lexical order.
  // An extra digit adds one leading L (larger than every digit).
  def stamp(n: BigInt): String = {
    require(n >= 0)
    val d = n.toString
    if (d.length <= 19) ("0" * (19 - d.length)) + d else ("L" * (d.length - 19)) + d
  }
  def number(s: String): BigInt = BigInt(s.dropWhile(_ == 'L'))

  // The byte alphabet excludes delimiters. An insert value carries the full
  // occurrence commitment and one ASCII code. Node hashing needs no side table.
  case class Edit(doc: String, field: String, author: String, grant: String, nonce: String,
                  kind: String, order: BigInt, letter: String, target: Option[Id],
                  preds: List[String], claim: String, index: Int) {
    require(List(doc,field,author,grant,nonce).forall(_.matches("[a-zA-Z0-9]{1,80}")))
    require(preds == preds.distinct.sorted && preds.forall(_.matches("[a-f0-9]{64}")))
    require(target.forall(i => i._1.matches("L*[0-9]{19,}") && stamp(number(i._1)) == i._1 && i._2.matches("[a-f0-9]{64}")))
    require(Set("direct","heads","cursor")(claim) && (if (claim == "cursor") index >= 0 else index == -1))
    require((kind == "put" && letter.matches("[a-z]") && order > 0) ||
            (kind == "del" && letter.isEmpty && target.isDefined && order == 0 && claim == "direct"))
    val body = List("effects1",doc,field,author,grant,nonce,kind,order.toString,letter,
      target.map(ref).getOrElse(""),preds.mkString(","),claim,index.toString).mkString("|")
    val event = digest(body)
    val node: Node = (finite(preds), if (kind == "del") Delete(target.get)
      else Insert((BigInt("1" + event,16) << 8) + letter.head.toInt, stamp(order), target))
    val address = hash(node)
    def creation: Id = { require(kind == "put"); (stamp(order),address) }
  }
  def hash(n: Node): String = {
    val op = n._2 match {
      case Insert(v,i,t) => "I|" + v.toString(16) + "|" + i + "|" + t.map(ref).getOrElse("")
      case Delete(t) => "D|" + ref(t)
    }
    digest("node1|" + contents(n._1).distinct.sorted.mkString(",") + "|" + op)
  }

  private def past(start: List[String], graph: List[Node]): Set[String] = {
    val edges = graph.map(n => hash(n) -> contents(n._1)).toMap
    @annotation.tailrec
    def visit(todo: List[String], seen: Set[String]): Set[String] = todo match {
      case Nil => seen
      case x :: xs if seen(x) => visit(xs,seen)
      case x :: xs => visit(edges.getOrElse(x,Nil) ::: xs,seen + x)
    }
    visit(start, Set.empty)
  }
  private def ancestor(g: fset[Node])(a: Node)(b: Node): Boolean =
    past(contents(b._1),contents(g))(hash(a))
  private val check = BFT_RGA.rga_check_and_apply(ancestor _,hash _)
  private val integrate = BFT_RGA.interpret_op_integer(hash _)
  private def visible(rows: Rows) = rows.collect { case (id,(v,false)) => id -> (v.toInt & 255).toChar }

  case class View(history: List[Node], rows: Rows, status: Map[String,String]) {
    def text = visible(rows).map(_._2).mkString
    def ids = visible(rows).map(_._1)
    def verdict(e: Edit) = status(e.event)
    def heads = history.map(hash).filterNot(history.flatMap(n => contents(n._1)).toSet).sorted
    def at(i: Int): Option[Id] = {
      require(i >= 0 && i <= ids.length)
      ids.take(i).lastOption
    }
    def insert(i: Int, c: String, by: String, grant: String, nonce: String, mode: String,
               field: String = "P"): Edit = {
      val anchor = at(i)
      val high = rows.map(row => number(row._1._1)).foldLeft(BigInt(0))(_ max _)
      Edit("book",field,by,grant,nonce,"put",high + 1,c,anchor,
        if (mode == "direct") anchor.toList.map(_._2) else heads,
        mode,if (mode == "cursor") i else -1)
    }
  }

  // A signed cursor promises a position in the declared past. It makes no
  // claim that the author enumerated every event known to their device.
  private def possible(e: Edit, history: List[Node]): Boolean = {
    val required = past(e.preds,history)
    val source = history.filter(n => required(hash(n))).foldLeft((Nil: Rows))(
      (rows,n) => integrate(n)(rows).get)
    val shown = visible(source)
    e.index <= shown.size && shown.take(e.index).lastOption.map(_._1) == e.target &&
      visible(integrate(e.node)(source).get).map(_._1) ==
        shown.map(_._1).patch(e.index,List(e.creation),0)
  }

  // Advance any ready node. Always execute in offered order within a pass.
  // Never synthesize a parent, rewrite a predecessor or silently change claim.
  def read(events: List[Edit], field: String = "P",
           permission: Edit => String = _ => "eligible"): View = {
    val attempts = events.filter(e => e.doc == "book" && e.field == field).distinct
    var votes = attempts.map(e => e.event -> permission(e)).toMap
    var state = (List.empty[Node],finite(List.empty[Node]))
    var rows: Rows = Nil
    var changed = true
    while (changed) {
      changed = false
      for (e <- attempts if votes(e.event) == "eligible") {
        val known = state._1.map(hash).toSet
        def finish(reason: String): Unit = { votes += e.event -> reason; changed = true }
        if (e.claim == "direct" && e.preds != e.target.toList.map(_._2)) finish("edges")
        else if (known(e.address)) {
          // A second authorized delete can represent the same RGA effect.
          require(state._1.contains(e.node))
          finish("accepted")
        } else if (e.preds.forall(known)) {
          val next = check(state)(e.node)
          if (next._1 == state._1) finish("invalid-target")
          else if (e.claim == "cursor" && !possible(e,state._1)) finish("false-cursor")
          else {
            rows = integrate(e.node)(rows).get
            state = next
            finish("accepted")
          }
        } else if (e.preds.exists(h => attempts.exists(a =>
            a.kind == "put" && a.address == h &&
            Set("denied","invalid-target","edges","false-cursor","blocked")(votes(a.event)))))
          finish("blocked")
      }
    }
    View(state._1, rows, votes.map { case (k,v) => k -> (if (v == "eligible") "waiting" else v) })
  }
}
