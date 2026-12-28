import javax.crypto.SecretKey

// Generated direct-effect contract only. No access to full-history replay.
object Basis {
  import Graph.{Edit, Id, stamp, number, ref, digest}
  import Packets.{Wire, Roster, open, seal, verify}

  // Keep the commitment to the actual node. Do not hash a substitute character.
  case class Record(event: String, address: String, field: String, author: String,
                    clock: String, target: Option[Id], edges: Boolean, letter: String) {
    def put = clock.nonEmpty
    def id: Id = { require(put); (clock,address) }
    def line = List("e",event,address,field,author,clock,target.map(ref).getOrElse(""),
      if (edges) "1" else "0",letter).mkString("|")
  }
  def checked(e: Edit): Record = {
    require(e.claim == "direct","unsupported view claim")
    Record(e.event,e.address,e.field,e.author,if (e.kind == "put") stamp(e.order) else "",
      e.target,e.preds == e.target.toList.map(_._2),e.letter)
  }

  type Rows = List[(Id,(String,Boolean))]
  case class Result(rows: Rows, status: Map[String,String], heads: List[String]) {
    def ids = rows.collect { case (id,(_,false)) => id }
    def text = rows.collect { case (_,(c,false)) => require(c.nonEmpty,"lost visible letter"); c }.mkString
    def high = rows.map(r => number(r._1._1)).foldLeft(BigInt(0))(_ max _)
  }

  // The cut belongs to this receiver. The roster fixes the slot for each actor.
  case class Store(scope: String, grants: Map[String,String] = Map.empty,
                   facts: Map[String,Record] = Map.empty, deny: Set[String] = Set.empty,
                   hide: Set[String] = Set.empty) {
    def receive(roster: Roster, group: SecretKey, wire: Wire): Store = {
      require(scope == binding(roster))
      val s = open(group,wire)
      if (s.startsWith("control1|")) {
        val Array("control1","book",owner,"P",action,event) =
          verify(roster.authors("A1"),s).split("[|]",-1)
        require(owner == roster.slot("A1") && event.matches("[0-9a-f]{64}"))
        action match {
          case "withdraw" => copy(hide = hide + event)
          case "exclude" => copy(deny = deny + event)
          case _ => throw new IllegalArgumentException("unknown control")
        }
      } else if (s.startsWith("rights1|")) {
        val cert = roster.cert(s)
        require(grants.get(cert.actor).forall(_ == cert.fields))
        copy(grants = grants.updated(cert.actor,cert.fields))
      } else {
        val incoming = checked(roster.edit(s))
        facts.get(incoming.event) match {
          case Some(old) =>
            // A re-encrypted retry cannot refill retired text.
            require(old == incoming || old == incoming.copy(letter=""))
            this
          case None => copy(facts = facts.updated(incoming.event,incoming))
        }
      }
    }

    // Only direct edges. Wake children from their *exact* predecessor.
    // The full interpreter checks the equivalent requirement via graph ancestry.
    private def evaluate(field: String, exclusions: Set[String]): Result = {
      val all = facts.values.filter(_.field == field).toList.sortBy(_.event)
      var votes = Map.empty[String,String]
      var integrated = Set.empty[String]
      var parents = Set.empty[String]
      var rows: Rows = Nil
      val resolved = scala.collection.mutable.Queue.empty[Record]
      def finish(a: Record, why: String): Unit = {
        votes += a.event -> why
        if (why == "accepted" && !integrated(a.address)) {
          // Reuse the exported list operations and the original element IDs.
          rows = if (a.put)
            BFT_RGA.insertb[Id,String](rows,(a.id,(a.letter,false)),a.target).get
          else BFT_RGA.delete[Id,String](rows,a.target.get).get
          integrated += a.address
          parents ++= a.target.map(_._2)
        }
        if (why == "accepted" || (a.put && why != "unproved")) resolved.enqueue(a)
      }
      val children = all.flatMap { a =>
        grants.get(a.author) match {
          case None => finish(a,"unproved"); None
          case Some(g) if !g.contains(field) || (a.put && exclusions(a.event)) =>
            finish(a,"denied"); None
          case _ if !a.edges => finish(a,"edges"); None
          case _ => a.target match {
            case None => finish(a,"accepted"); None
            case Some((_,h)) => Some(h -> a)
          }
        }
      }.groupBy(_._1)
      while (resolved.nonEmpty) {
        val parent = resolved.dequeue()
        children.getOrElse(parent.address,Nil).foreach { case (_,child) =>
          if (!votes.contains(child.event)) {
            val result = if (votes(parent.event) != "accepted") "blocked"
              else if (!parent.put || child.target != Some(parent.id)) "invalid-target"
              else "accepted"
            finish(child,result)
          }
        }
      }
      all.foreach(a => if (!votes.contains(a.event)) votes += a.event -> "waiting")
      Result(rows,votes,(integrated -- parents).toList.sorted)
    }
    lazy val historical = evaluate("P",Set.empty)
    lazy val active = if (deny.isEmpty) historical else evaluate("P",deny)
    lazy val other = evaluate("Q",Set.empty)
    def verifiedHides = hide.filter(id => facts.get(id).exists(a =>
      a.author == "A1" && historical.status.get(id).contains("accepted")))
    def p = if (hide.nonEmpty) None else Some(active.text)
    def q = other.text

    // A valid deletion in this policy can only lose effect if its insertion
    // also leaves the active graph. Unknown rights and pending anchors can heal.
    def compact: Store = {
      val dead = (active.rows ::: other.rows).collect { case (id,(_,true)) => id }.toSet
      val reduced = facts.map { case (id,a) =>
        val status = if (a.field == "P") active.status(id) else other.status(id)
        val retire = a.put && (dead(a.id) || (a.field == "P" && hide.nonEmpty) ||
          Set("denied","blocked","invalid-target","edges")(status))
        id -> (if (retire) a.copy(letter="") else a)
      }
      copy(facts=reduced)
    }

    def encode: String = {
      val lines = grants.map { case (a,g) => "g|" + a + "|" + g }.toList :::
        facts.values.map(_.line).toList ::: deny.toList.map("d|" + _) ::: hide.toList.map("h|" + _)
      (("basis1|" + scope) :: lines.sorted).mkString("\n")
    }
  }

  def binding(r: Roster): String = digest("direct1|book|" +
    r.authors.keys.toList.sorted.map(a => r.slot(a)).mkString("|"))
  def empty(r: Roster) = Store(binding(r))

  // Restore only from a prior locally verified image with a separate pin.
  // Never import a peer's state/key pair as evidence.
  case class Pin(scope: String, generation: Long, hash: String)
  private def hashImage(w: Wire): String = Graph.hex(
    java.security.MessageDigest.getInstance("SHA-256").digest(w.toArray))
  def close(s: Store, local: SecretKey, prior: Option[Pin]): (Pin,Wire) = {
    require(prior.forall(_.scope == s.scope))
    val generation = Math.addExact(prior.map(_.generation).getOrElse(0L),1L)
    val image = seal(local,generation.toString + "\n" + s.compact.encode)
    (Pin(s.scope,generation,hashImage(image)),image)
  }
  def reopen(r: Roster, local: SecretKey, pin: Pin, image: Wire): Store = {
    require(binding(r) == pin.scope && hashImage(image) == pin.hash)
    val generation :: header :: lines = open(local,image).split("\n",-1).toList
    require(generation == pin.generation.toString && header == "basis1|" + pin.scope)
    val result = lines.foldLeft(empty(r)) { (s,line) =>
      line.split("[|]",-1) match {
        case Array("g",a,g) => s.copy(grants=s.grants.updated(a,g))
        case Array("d",e) => s.copy(deny=s.deny + e)
        case Array("h",e) => s.copy(hide=s.hide + e)
        case Array("e",id,h,f,a,c,t,b,value) =>
          val target = if (t.isEmpty) None else {
            val Array(clock,address) = t.split(":",-1)
            Some((clock,address))
          }
          val fact = Record(id,h,f,a,c,target,b == "1",value)
          s.copy(facts=s.facts.updated(id,fact))
        case _ => throw new IllegalArgumentException("unknown record")
      }
    }
    require(result.encode == (header :: lines).mkString("\n"))
    result
  }
}
