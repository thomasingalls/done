object Cuts {
  import Graph._
  import Packets._
  def main(args: Array[String]): Unit = {
    for (mode <- Three.claims) {
      val worlds = List(false,true).map { allow =>
        val w = new Fixture(allow)
        import w._
        val x = read(Nil).insert(0,"x","A2",roster.slot("A2"),fresh(),mode)
        val z = read(List(x)).insert(1,"z","C",roster.slot("C"),fresh(),mode)
        val r = read(List(x,z)).insert(0,"r","C",roster.slot("C"),fresh(),mode)
        // The withdrawal context is deliberately withheld for these cuts.
        // Confirmed as well as pending withdrawals are tested by Loss.
        val o = read(List(x,z)).insert(2,"o","A1",roster.slot("A1"),fresh(),"direct")
        val facts = Map(0 -> packet(x), 1 -> packet(z), 2 -> packet(r),
          3 -> grants("A2"), 4 -> grants("C"), 6 -> Loss.ruling(w,"exclude",x),
          7 -> Loss.ruling(w,"withdraw",o))
        (w,List(x,z,r),facts)
      }
      for (m <- 0 until 256) {
        val (w,events,facts) = worlds((m >> 5) & 1)
        val input = facts.toList.sortBy(_._1).collect { case (i,v) if (m & (1 << i)) != 0 => v }
        def project(ws: List[Wire]) = {
          val p = new Loss.Projection(w.roster,w.group)
          p.accept(ws)
          val v = p.raw
          val states = events.map(e => v.status.getOrElse(e.event,"absent"))
          (v.rows,v.heads,List(mode,m.toString) ::: states ::: List(p.p.getOrElse("-")))
        }
        val observed = project(input)
        require(observed == project(input.reverse),s"$mode cut $m")
        println(observed._3.mkString(","))
      }
    }
  }
}
