import scala.util.Try

object Schedules {
  import Graph._
  import Packets._
  import Basis.{Store,Pin}

  // Derive the new user command from the replacement's own state.
  def next(f: Fixture, s: Store): Edit = {
    val (field,view) = if (s.p.isDefined) ("P",s.active) else ("Q",s.other)
    val left = view.ids.headOption
    Edit("book",field,"B",f.roster.slot("B"),fresh(),"put",view.high+1,"n",
      left,left.toList.map(_._2),"direct",-1)
  }

  def main(args: Array[String]): Unit = {
    var count,checks = 0
    for (same <- List(false,true)) {
      val t = Trace.restore(same)
      import t._
      val local = key()
      val otherDelete = f.packet(Trace.erase(f,x,"C"))
      val q = read(Nil,"Q").insert(0,"q","B",f.roster.slot("B"),fresh(),"direct","Q")
      val cuts = List(deleted,excluded,unknown,deleted ::: List(wo,hidden,f.packet(q)),
        deleted ::: List(otherDelete,wo,deny,hidden),rights ::: List(wx,wy))
      for (prefix <- cuts) {
        val (pin,image) = Basis.close(Compare.load(f,prefix),local,None)
        for (perm <- late.permutations) {
          var s = Basis.reopen(f.roster,local,pin,image)
          var all = prefix
          def observe(): Unit = {
            Compare.check(f,all,s)
            checks += 1
          }
          def receive(w: Wire): Unit = {
            all = all :+ w
            s = s.receive(f.roster,f.group,w)
            observe()
          }
          perm.take(2).foreach(receive)
          val (nextPin,second) = Basis.close(s,local,Some(pin))
          s = Basis.reopen(f.roster,local,nextPin,second)
          observe()
          perm.drop(2).foreach(receive)
          val retry = f.packet(z)
          require(retry != wz && s.receive(f.roster,f.group,retry) == s)
          receive(retry)
          val command = next(f,s)
          val earlier = full(all)
          val oracle = if (command.field == "P") earlier.raw
            else f.bob(all.filterNot(w => open(f.group,w).startsWith("control1|"))).view("Q")
          val native = oracle.insert(math.min(1,oracle.ids.length),"n","B",f.roster.slot("B"),
            command.nonce,"direct",command.field)
          require(native == command)
          receive(f.packet(command))
          require((if (command.field == "P") s.active else s.other).status(command.event) == "accepted")
          count += 1
        }
      }
    }
    require(count == 288 && checks == 2016)
    println(s"schedules=$count comparisons=$checks exact-next=$count")
  }
}

object Guards {
  import Graph._
  import Packets._
  import Basis._
  def main(args: Array[String]): Unit = {
    val t = Trace.restore(same=true)
    import t._
    val local = key()
    val first = Compare.load(f,deleted)
    val (pin,image) = close(first,local,None)
    val bob = reopen(f.roster,local,pin,image)
    require(bob.facts(x.event).letter.isEmpty && bob.facts(y.event).letter == "x")
    val (nextPin,next) = close(bob.receive(f.roster,f.group,deny),local,Some(pin))
    val otherRoster = new Fixture(true).roster
    val damaged = List(image.updated(0,(image.head ^ 1).toByte),image.dropRight(1),
      seal(local,"1\n" + bob.copy(facts=bob.facts - d.event).encode))
    damaged.foreach(w => require(Try(reopen(f.roster,local,pin,w)).isFailure))
    require(Try(reopen(f.roster,key(),pin,image)).isFailure)
    require(Try(reopen(otherRoster,local,pin,image)).isFailure)
    require(Try(reopen(f.roster,local,pin.copy(generation=2),image)).isFailure)
    require(Try(reopen(f.roster,local,nextPin,image)).isFailure)
    require(Try(reopen(f.roster,local,pin,next)).isFailure)
    require(reopen(f.roster,local,nextPin,next).active.status(x.event) == "denied")

    val bad = open(f.group,wx).split("~")
    val replacement = y.body + "~" + bad(1)
    val liar = seal(f.group,replacement)
    require(Try(bob.receive(f.roster,f.group,liar)).isFailure)
    require(Try(bob.receive(f.roster,f.group,Loss.ruling(f,"withdraw",x,"B"))).isFailure)
    require(Try(bob.receive(f.roster,f.group,f.packet(z.copy(claim="heads")))).isFailure)
    require(Try(bob.receive(f.roster,f.group,f.packet(z.copy(claim="cursor",index=1)))).isFailure)
    val badTarget = z.copy(target=Some((stamp(2),x.address)))
    val badEdges = z.copy(preds=Nil)
    val mutant = List(badTarget,badEdges).map(f.packet)
    val result = mutant.foldLeft(bob)((s,w) => s.receive(f.roster,f.group,w))
    Compare.check(f,deleted ::: mutant,result)
    require(result.active.status(badTarget.event) == "invalid-target")
    require(result.active.status(badEdges.event) == "edges")

    // Remove protections *before* sealing, so a valid local pin alone cannot
    // be the reason the control passes. The full reader detects the drift.
    def catches(s: Store, packets: List[Wire]): Unit = {
      val (n,w) = close(s,local,None)
      require(Try(Compare.check(f,packets,reopen(f.roster,local,n,w))).isFailure)
    }
    catches(first.copy(facts=first.facts - d.event),deleted)
    val noDeny = Compare.load(f,excluded).copy(deny=Set.empty)
    catches(noDeny,excluded)
    val withdrawn = deleted ::: List(wo,hidden)
    catches(Compare.load(f,withdrawn).copy(hide=Set.empty),withdrawn)
    val retarget = first.facts(d.event).copy(target=Some(y.creation))
    catches(first.copy(facts=first.facts.updated(d.event,retarget)),deleted)

    val noRights = Trace.restore(allowX=false)
    val prefix = noRights.rights ::: List(noRights.wx,noRights.wy)
    val (np,nw) = close(Compare.load(noRights.f,prefix),local,None)
    val no = reopen(noRights.f.roster,local,np,nw)
    val lateState = noRights.late.foldLeft(no)((s,w) =>
      s.receive(noRights.f.roster,noRights.f.group,w))
    Compare.check(noRights.f,prefix ::: noRights.late,lateState)
    require(lateState.active.status(noRights.z.event) == "blocked" && lateState.p.contains("r"))
    println("8 image, 4 wire/contract, 2 target, 4 pre-seal removal controls and signed denial passed")
  }
}
