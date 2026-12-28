object Three {
  import Graph._

  val claims = List("direct","heads","cursor")
  def edits(mode: String): List[Edit] = {
    val x = read(Nil).insert(0,"x","Alice","a","one",mode)
    val z = read(List(x)).insert(1,"z","Carol","c","two",mode)
    val r = read(List(x,z)).insert(0,"r","Carol","c","three",mode)
    List(x,z,r)
  }

  def main(args: Array[String]): Unit = {
    for (mode <- claims) {
      val all @ List(x,z,r) = edits(mode)
      val source = read(all)
      require(source.text == "rxz" && source.ids == List(r,x,z).map(_.creation))
      val early = read(List(r))
      require(early.text == (if (mode == "direct") "r" else ""))
      require(read(List(z)).verdict(z) == "waiting")
      for (delivery <- all.permutations) {
        val peer = read(delivery)
        require(peer.status == source.status && peer.rows == source.rows && peer.heads == source.heads)
        val next = peer.insert(1,"b","Bob","b","four",mode)
        require(read(next :: delivery).text == "rbxz")
      }
      val stale = r.copy(order = 1L)
      // Ties depend on hashes. Force x strictly above a low root insertion.
      val high = x.copy(order = 2L)
      val bad = stale.copy(preds = if (mode == "direct") Nil else List(high.address))
      val view = read(List(high,bad))
      if (mode == "cursor") {
        require(view.verdict(bad) == "false-cursor")
        require(read(all.init :+ r.copy(index = 1)).verdict(r.copy(index = 1)) == "false-cursor")
      } else require(view.text == "xr")
      println(s"$mode r-alone=${early.verdict(r)} reunited=${source.text} arrivals=6 stale=${view.text}")
    }
  }
}
