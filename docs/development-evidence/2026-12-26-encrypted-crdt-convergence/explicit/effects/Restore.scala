object Restore {
  import Graph._
  import Packets._

  def main(args: Array[String]): Unit = {
    val w = new Fixture(true)
    import w._
    val rights = grants.values.toList
    val x = read(Nil).insert(0,"x","A2",roster.slot("A2"),fresh(),"direct")
    def put(v: View, i: Int, s: String) = v.insert(i,s,"C",roster.slot("C"),fresh(),"direct")
    val z = put(read(List(x)),1,"z")
    val r = put(read(List(x,z)),0,"r")
    val d = Edit("book","P","B",roster.slot("B"),fresh(),"del",0,"",Some(x.creation),
      List(x.address),"direct",-1)
    val d2 = d.copy(author = "C",grant = roster.slot("C"),nonce = fresh())
    require(d.event != d2.event && d.address == d2.address)
    // Identical signed input is indistinguishable from retry.
    require(bob(rights ::: List(packet(x),packet(x.copy()))).view().ids == List(x.creation))

    for (y <- List(x.copy(letter = "y"), x.copy(nonce = fresh()))) {
      require(y.creation._1 == x.creation._1 && y.address != x.address)
      val source = List(x,y,z,r,d)
      val all = source.map(packet)
      val full = bob(rights ::: all).view()
      require(full.ids.head == r.creation && full.ids.toSet == Set(r,z,y).map(_.creation))
      require(full.rows.filter(_._2._2).map(_._1) == List(x.creation))
      val withoutX = bob(rights ::: all.tail).view()
      require(withoutX.ids == List(r.creation,y.creation))
      require(withoutX.verdict(z) == "waiting" && withoutX.verdict(d) == "waiting")
      val coalesced = bob(rights ::: (packet(d2) :: all)).view()
      require(coalesced.verdict(d2) == "accepted" && coalesced.verdict(d) == "accepted")
      require(coalesced.history.length == 5 && coalesced.status.size == 6 && coalesced.rows == full.rows)

      val follow = put(full,full.ids.indexOf(z.creation)+1,"f")
      val expected = full.ids.patch(full.ids.indexOf(z.creation)+1,List(follow.creation),0)
      val signed = packet(follow)
      var count = 0
      for (perm <- all.permutations) {
        val sink = bob(rights ::: perm)
        val v = sink.view()
        require(v.rows == full.rows && v.heads == full.heads && v.status == full.status)
        require(sink.receive(signed) && sink.view().ids == expected)
        count += 1
      }
      require(count == 120)
      println(s"restored sameLetter=${x.letter == y.letter} schedules=$count tombstone=x exact-follow=yes")
    }

    // Substitutions by another group reader, then by a real signing principal.
    val peer = bob(rights ::: List(packet(x),packet(z)))
    def rejected(wire: Wire): Unit = {
      val old = peer.view()
      require(!peer.receive(wire) && peer.view() == old)
    }
    val raw = open(group,packet(z))
    def swap(e: Edit) = seal(group,e.body + raw.substring(raw.indexOf('~')))
    rejected(swap(z.copy(field = "Q")))
    rejected(swap(z.copy(grant = x.grant)))
    rejected(swap(z.copy(target = None)))
    rejected(packet(z.copy(doc = "other")))
    rejected(packet(z.copy(grant = x.grant)))
    rejected(seal(group,sign(actors("B"),z.body)))
    rejected(seal(group,sign(actors("B"),Cert("B",roster.slot("B"),"PQ").body)))
    val broken = packet(r)
    rejected(broken.updated(12,(broken(12) ^ 1).toByte))

    val wrongId = z.copy(target = Some((stamp(2),x.address)))
    val noEdge = z.copy(preds = Nil)
    val foreign = x.copy(field = "Q")
    val wrongField = z.copy(preds = List(foreign.address), target = Some(foreign.creation))
    val attack = bob(rights ::: List(x,wrongId,noEdge,foreign,wrongField,r).map(packet))
    require(attack.view().verdict(wrongId) == "invalid-target")
    require(attack.view().verdict(noEdge) == "edges")
    require(attack.view().verdict(wrongField) != "accepted" && attack.view().text == "rx")
    require(attack.view("Q").text == "x")
    // Both nodes exist. A member of this graph outside the declared past
    // cannot satisfy the authenticated ancestor requirement.
    val rival = x.copy(letter = "y")
    val unrelated = z.copy(claim = "heads",preds = List(rival.address))
    val bad = bob(rights ::: List(x,rival,unrelated).map(packet)).view()
    require(bad.verdict(unrelated) == "invalid-target")
    println("8 substitution controls, 4 signed target controls, retry and distinct delete attestations passed")
  }
}
