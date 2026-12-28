import java.nio.file.{Files,Path,StandardCopyOption}

// The only full-history calls in the differential are in the fixture and
// oracle. Neither is passed to the replacement reader.
object Trace {
  import Graph._
  import Packets._
  def oracle(f: Fixture, packets: List[Wire]): Loss.Projection = {
    val p = new Loss.Projection(f.roster,f.group)
    p.accept(packets)
    p
  }

  def erase(f: Fixture, x: Edit, author: String = "B") =
    Edit("book",x.field,author,f.roster.slot(author),fresh(),"del",0,"",Some(x.creation),
      List(x.address),"direct",-1)

  // Two independently reopened copies of Carol see different restored A2
  // occurrences at the same clock. They retain the same credential.
  case class Return(f: Fixture, x: Edit, y: Edit, z: Edit, v: Edit, r: Edit,
                    wx: Wire, wy: Wire, wz: Wire, wv: Wire, wr: Wire,
                    returnedX: Wire, oldSide: String) {
    val rights = f.grants.toList.sortBy(_._1).map(_._2)
    val d = erase(f,x)
    val wd = f.packet(d)
    val deny = Loss.ruling(f,"exclude",x)
    val owner = read(List(x)).insert(1,"o","A1",f.roster.slot("A1"),fresh(),"direct")
    val wo = f.packet(owner)
    val hidden = Loss.ruling(f,"withdraw",owner)
    val deleted = rights ::: List(wx,wy,wd)
    val excluded = rights ::: List(wx,wy,deny)
    val unknown = rights ::: List(wy)
    val late = List(wz,wv,wr,returnedX)
    def full(ws: List[Wire]) = oracle(f,ws)
  }

  private def copyBranch(src: Path, dest: Path): Unit = {
    val files = Files.list(src)
    try files.forEach(p => Files.copy(p,dest.resolve(p.getFileName),StandardCopyOption.COPY_ATTRIBUTES))
    finally files.close()
  }

  def restore(same: Boolean = false, allowX: Boolean = true): Return = {
    val f = new Fixture(allowX)
    import f._
    val keyC = key()
    val keyA = key()
    def branch(dir: Path, by: String) =
      new Offline.Branch(dir,if (by == "C") keyC else keyA,group,roster,by,actors(by))
    var result: Option[Return] = None
    Offline.trial { a => Offline.trial { clone => Offline.trial { old =>
      Offline.trial { left => Offline.trial { right =>
        val x = branch(a,"A2").typeAt(0,"x","direct")
        copyBranch(a,clone)
        val wx = branch(a,"A2").outbox.head
        val returnedX = branch(clone,"A2").outbox.head
        require(wx != returnedX && open(group,wx) == open(group,returnedX))
        val y = x.copy(nonce=fresh(),letter=if (same) "x" else "y")
        val wy = packet(y)
        require(y.creation._1 == x.creation._1 && y.address != x.address)
        branch(old,"C").observe(wx)
        copyBranch(old,left)
        branch(right,"C").observe(wy)
        val z = branch(left,"C").typeAt(1,"z","direct")
        val r = branch(left,"C").typeAt(0,"r","direct")
        val v = branch(right,"C").typeAt(1,"v","direct")
        val List(wz,wr) = branch(left,"C").outbox
        val List(wv) = branch(right,"C").outbox
        require(branch(old,"C").original == List(x))
        require(branch(left,"C").original == List(x,z,r))
        require(branch(right,"C").original == List(y,v))
        result = Some(Return(f,x,y,z,v,r,wx,wy,wz,wv,wr,returnedX,branch(left,"C").preview("P").text))
      }}
    }}}
    result.get
  }
}

object Distinguish {
  def main(args: Array[String]): Unit = {
    val t = Trace.restore(same=true)
    import t._
    val histories = List(deleted,excluded,unknown)
    val cuts = histories.map(full)
    require(cuts.map(_.p).distinct == List(Some("x")))
    require(cuts.forall(_.raw.ids == List(y.creation)))
    val afterZ = histories.map(ws => full(ws :+ wz).raw.verdict(z))
    require(afterZ == List("accepted","blocked","waiting"))
    val afterX = histories.map(ws => full(ws :+ returnedX).raw.ids.size)
    require(afterX == List(1,1,2))
    require(histories.forall(ws => full(ws :+ wr).raw.verdict(r) == "accepted"))
    require(histories.forall(ws => full(ws :+ wv).raw.verdict(v) == "accepted"))
    println("same visible y and ID | z=" + afterZ.mkString("/") + " | visible after replay x=" +
      afterX.mkString("/") + " | r,v always accepted")
  }
}
