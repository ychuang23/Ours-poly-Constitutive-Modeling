C     Taylor impact: regularized modified Johnson-Cook hardening
C     Single compilation unit. Abaqus provides vaba_param.inc.
C     *Plastic, hardening=USER, properties=12
C       A, B, n, C1, C, rate0, Tref, Tmelt
C       E, nu, Eref, nuref
C     Use consistent stress units, kelvin and inverse seconds.
C     No mutable global data. All three tangents follow the same
C     regularized stress law. Use Abaqus/Explicit double=both.
      subroutine vuhard(nblock, jElem, kIntPt, kLayer, kSecPt,
     &     lAnneal, stepTime, totalTime, dt, cmname,
     &     nstatev, nfieldv, nprops, props, tempOld, tempNew,
     &     fieldOld, fieldNew, stateOld, eqps, eqpsRate,
     &     yield, dyieldDtemp, dyieldDeqps, stateNew)
      use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
      include 'vaba_param.inc'
C     Let the Abaqus precision include select the real kind of one.
      parameter (one=1.0d0)
      integer, parameter :: wp=kind(one)
      integer nblock, jElem(nblock), kIntPt, kLayer, kSecPt
      integer lAnneal, nstatev, nfieldv, nprops, k
      character*80 cmname
      real(wp) stepTime, totalTime, dt, props(nprops)
      real(wp) tempOld(nblock), tempNew(nblock)
      real(wp) fieldOld(nblock,nfieldv), fieldNew(nblock,nfieldv)
      real(wp) stateOld(nblock,nstatev), stateNew(nblock,nstatev)
      real(wp) eqps(nblock), eqpsRate(nblock), yield(nblock)
      real(wp) dyieldDtemp(nblock), dyieldDeqps(nblock,2)

      real(wp), parameter :: epJoin=1.0e-6_wp
      real(wp), parameter :: meltWidth=1.0_wp
      real(wp) a,b,n,c1,c,rate0,tr,tm,et,nu,eref,nuref
      real(wp) pref, ep, rate, t, gap, u, x, q, dq, th
      real(wp) h,dh,r,dr,drdt,s,ds,amp,ln2,log0,scale
      real(wp) epJoinN
      character*96 problem

C     Check the material card before accessing its entries.
      problem='Expected 12 properties in the USER hardening card.'
      if (nprops.ne.12) go to 900
      problem='Non-finite material property.'
      if (.not.all(ieee_is_finite(props))) go to 900
      a=props(1)
      b=props(2)
      n=props(3)
      c1=props(4)
      c=props(5)
      rate0=props(6)
      tr=props(7)
      tm=props(8)
      et=props(9)
      nu=props(10)
      eref=props(11)
      nuref=props(12)

      problem='Require A>0, B>=0, 0<n<=1, C1>=0, C>=0, rate0>0.'
      if (a.le.0.or.b.lt.0.or.n.le.0.or.n.gt.one.or.
     &    c1.lt.0.or.c.lt.0.or.rate0.le.0) go to 900
      problem='Use kelvin with Tr>0 and Tm-Tr greater than 1 K.'
      if (tr.le.0.or.tm-tr.le.meltWidth) go to 900
      problem='Require positive moduli and -1 < nu, nuRef < 0.5.'
      if (et.le.0.or.eref.le.0.or.nu.le.-one.or.nu.ge.0.5_wp
     &    .or.nuref.le.-one.or.nuref.ge.0.5_wp) go to 900

      pref=sqrt((et/eref)*((one+nuref)/(one+nu))/(tm-tr))
      epJoinN=epJoin**n
      log0=log(rate0)
      ln2=log(2.0_wp)
      if (nstatev.gt.0) then
         stateNew=stateOld
         if (lAnneal.eq.1) stateNew=0.0_wp
      end if

      do k=1,nblock
         ep=eqps(k)
         rate=eqpsRate(k)
         t=tempNew(k)
         if (.not.ieee_is_finite(ep).or.
     &       .not.ieee_is_finite(rate).or.
     &       .not.ieee_is_finite(t)) then
            call xplb_abqerr(-2,
     &       'VUHARD: non-finite input at element %I.',
     &       jElem(k),0.0_wp,' ')
            call xplb_exit
            return
         end if

C        Fully molten material. Never divide by zero softening.
         gap=tm-t
         if (gap.le.0) then
            yield(k)=0.0_wp
            dyieldDeqps(k,1)=0.0_wp
            dyieldDeqps(k,2)=0.0_wp
            dyieldDtemp(k)=0.0_wp
            cycle
         end if

C        H(ep): match both ep**n and its slope at epJoin.
         if (ep.le.0) then
            h=a
            dh=0.0_wp
         else if (ep.lt.epJoin) then
            u=ep/epJoin
            h=a+b*epJoinN*u*u*((3-n)+(n-2)*u)
            dh=b*epJoinN*u*(2*(3-n)+3*(n-2)*u)/epJoin
         else
            amp=b*ep**n
            h=a+amp
            dh=n*amp/ep
         end if

C        R(rate,T): reference plateau, C1 blend, then exact log.
C        No log(0), rate/rate0 overflow or upper rate clipping.
         if (rate.le.rate0) then
            q=0.0_wp
            dq=0.0_wp
         else
            x=log(rate)-log0
            if (x.lt.ln2) then
               u=x/ln2
               q=ln2*u*u*(2-u)
               dq=u*(4-3*u)/rate
            else
               q=x
               dq=one/rate
            end if
         end if
         th=tanh(c*q)
         r=one+c1*th*(t/tr)
         dr=c1*(t/tr)*c*(one-th)*(one+th)*dq
         drdt=c1*th/tr

C        S(T): E and nu are real, fixed card inputs. Match the
C        square root and its slope one kelvin below melting.
         if (gap.lt.meltWidth) then
            u=gap/meltWidth
            scale=pref*sqrt(meltWidth)
            s=scale*u*u*(2.5_wp-1.5_wp*u)
            ds=-scale*u*(5.0_wp-4.5_wp*u)/meltWidth
         else
            s=pref*sqrt(gap)
            ds=-0.5_wp*s/gap
         end if

         yield(k)=h*r*s
         dyieldDeqps(k,1)=dh*r*s
         dyieldDeqps(k,2)=h*dr*s
         dyieldDtemp(k)=h*(drdt*s+r*ds)
      end do
      return

  900 call xplb_abqerr(-2,problem,0,0.0_wp,' ')
      call xplb_exit
      return
      end subroutine vuhard
