object Compare {
  import Graph._
  import Packets._
  import Basis.{Store,Result}
  def load(f: Fixture, packets: List[Wire]): Store =
    packets.foldLeft(Basis.empty(f.roster))((s,w) => s.receive(f.roster,f.group,w))

  def same(actual: Result, expected: View): Unit = {
    require(actual.status == expected.status,"decisions")
    require(actual.heads == expected.heads,"heads")
    require(actual.rows.map(r => (r._1,r._2._2)) == expected.rows.map(r => (r._1,r._2._2)),"ordered ids and tombstones")
    actual.rows.zip(expected.rows).foreach { case ((_,(c,_)),(_, (v,_))) =>
      if (c.nonEmpty) require(c == (v.toInt & 255).toChar.toString,"retained payload")
    }
    require(actual.high == expected.rows.map(r => number(r._1._1)).foldLeft(BigInt(0))(_ max _))
  }
  def check(f: Fixture, all: List[Wire], s: Store): Unit = {
    val full = Trace.oracle(f,all)
    same(s.active,full.raw)
    same(s.historical,full.history)
    same(s.other,f.bob(all.filterNot(w => open(f.group,w).startsWith("control1|"))).view("Q"))
    require(s.p == full.p && s.q == full.q && s.verifiedHides == full.verifiedHides)
  }
  def main(args: Array[String]): Unit = {
    val t = Trace.restore(same=true)
    import t._
    val local = key()
    val prefixes = List(deleted,excluded,unknown,deleted ::: List(wo,hidden,deny),
      deleted.filterNot(_ == f.grants("A2")),unknown :+ wz)
    for (prefix <- prefixes) {
      val initial = load(f,prefix)
      val (pin,image) = Basis.close(initial,local,None)
      val bob = Basis.reopen(f.roster,local,pin,image)
      check(f,prefix,bob)
      if (prefix == deleted || prefix == excluded) require(bob.facts(x.event).letter.isEmpty)
      if (prefix == (unknown :+ wz)) require(bob.facts(z.event).letter == "z")
      var history = prefix
      var current = bob
      for (packet <- late ::: List(f.grants("A2"),wd,wo,hidden,deny)) {
        history = history :+ packet
        current = current.receive(f.roster,f.group,packet)
        check(f,history,current)
      }
      val (pin2,image2) = Basis.close(current,local,Some(pin))
      val again = Basis.reopen(f.roster,local,pin2,image2)
      check(f,history,again)
      require(again.facts.values.filter(_.put).forall(_.letter.isEmpty))
    }
    println("six cuts, nine late deliveries and second reopen each matched")
  }
}
