#let title = "Exact Screening and Approximation Limits for Ridge Gains from Partial ReLU Activations"
#set document(title:title, date:none)
#let ink=rgb("#182431")
#let teal=rgb("#07585d")
#let muted=rgb("#384c58")
#let tint=rgb("#edf4f4")
#set page(paper:"a4", margin:(x:26mm,y:24mm),
  numbering: if sys.inputs.at("folio",default:"")=="external" {none} else {"1"},
  number-align:center)
#set text(font:"Libertinus Serif",size:11.35pt,lang:"en",region:"US",fill:ink)
#set par(leading:.55em,spacing:.86em,justify:true)
#show math.equation: set text(font:"New Computer Modern Math",size:10.9pt)
#show math.equation.where(block:true): set block(above:.82em,below:.82em)
#show heading.where(level:1): it => block(above:0pt,below:12pt)[#text(size:17pt,weight:"bold",fill:ink)[#it.body]]
#show heading.where(level:2): it => block(above:13pt,below:7pt)[#text(size:12.7pt,weight:"bold",fill:teal)[#it.body]]
#let emphlabel(t)=text(fill:teal,weight:"bold")[#t#h(.45em)]
#let statement(body) = block(width:100%,above:10pt,below:10pt,inset:(x:11pt,y:9pt),fill:tint,stroke:(left:1.45pt+teal),body)
#let refs(key)=text(fill:teal)[#box[\[#key\]]]
#let qed=h(.32em)+box(rect(width:5.7pt,height:5.7pt,fill:teal,stroke:none))
#let note(body)=block(width:100%,above:7pt,below:7pt)[#set text(size:10.2pt,fill:muted)
#set par(leading:.51em,spacing:.65em)
#body]
#let cap(no,body)=block(above:10pt,below:5pt)[#set text(size:10.5pt)
#text(fill:teal,weight:"bold")[Table #no.] #body]
#let tab(cols,..cells)=block(above:4pt,below:6pt)[
#set text(size:10.4pt)
#set par(leading:.46em,justify:false)
#table(columns:cols,stroke:(x,y)=>(bottom:.45pt+rgb("#becfd1")),fill:(x,y)=>if y==0 {tint},inset:(x:5.5pt,y:5.2pt),align:horizon+left,..cells)
]
#let one=math.bold($1$)
#let tr=math.top
#let rk=math.op("rank")
#let degv=math.op("deg")
#let KX=$K_X$
#let Kn=$K_+$
#let UX=$U_X$
#let Un=$U_+$

#block(width:100%)[#set par(leading:.28em,justify:false)
#text(size:21pt,weight:"bold")[Exact Screening and Approximation Limits for\ Ridge Gains from Partial ReLU Activations]]
#v(6pt)
#line(length:100%,stroke:1pt+teal)
#v(4pt)
#block(width:100%,inset:(x:8pt))[
#set text(size:10.8pt)
#set par(leading:.55em)
#emphlabel[Abstract.]When a feature enters a ridge regression, refitting the existing coefficients can change which candidate wins. We bound the gain from a new rectified linear unit (ReLU) when only some activations are observed. The remaining entries are summarized by their inner product with the residual and their squared norm. Allowing arbitrary nonnegative completions can inflate the sharp upper bound by a factor linear in the sample size $N$. Even with the input matrix, a polynomial-time algorithm guaranteeing a one-sided $o(N)$ factor would imply P = NP. The construction uses two penalized existing features, strictly positive residuals, bounded labels, and a feasible candidate on both sides of the gap. A spectral bound matches the order of the gap. We give NP-completeness results for exact comparisons and polynomial-time algorithms under two different rank restrictions. The hardness results concern hidden candidate parameters. We separately evaluate a screening rule for explicit candidate pools.
]
#v(13pt)

= 1. Why a refit can change the winner

In forward selection, one can often save work by discarding a feature as soon as its best possible gain falls below the current record. The decision depends on what remains unknown about the feature. A small example shows why the usual measure of agreement with the residual can leave the winner undecided.

Suppose a ridge model predicts a single constant. With labels $(10\/3,10\/3,8\/3)$ and a unit penalty on the squared constant, the fitted value is $7\/3$ and the residual is $r=(1,1,1\/3)$. A new feature is zero on the first row. On the last two rows its inner product with the residual is one and its squared norm is one. Can this feature beat a competitor that has already been scored?

#cap(1)[Two completions of the same summary give opposite answers.]
#tab((1.15fr,1.14fr,1.1fr,.78fr),
 [*Feature*],[*Activations*],[*Gain after refit*],[*Outcome*],
 [Completion A],[$(0,1,0)$],[$4\/7 approx 0.571$],[Loses],
 [Completion B],[$(0,0.8,0.6)$],[$100\/151 approx 0.662$],[Wins],
 [Competitor],[$(1.1,0,0)$],[$484\/763 approx 0.634$],[Benchmark],
)
With the old coefficient frozen, both completions reduce the objective by $1\/2$. Refitting the constant favors B because its entries have a larger sum. For these three observations the gain from a column $z$ is
$ G(z) = (r^tr z)^2 / (1+norm(z)^2 - (sum_i z_i)^2/4). $

All three columns come from the same two-dimensional inputs. On row $i=0,1,2$, use $(i,i^2)$ and take the positive parts of $2 i-i^2$, $1.3i-0.5i^2$, and $1.1(1-i)$, respectively. A rule that discards the feature on this evidence would fail in case B.

This example raises two distinct questions. How much does a bound improve when it uses the geometry of the input rows? How hard is it to compute that improvement when the parameters that generated the feature are hidden? We answer both in the worst case and return to explicit feature pools in Section 11.

#pagebreak()
= 2. What the screening rule can see

Let $H in RR^(N times p)$ contain the old features, let $y in RR^N$ be the response, and take $lambda>0$. All output coefficients, including any intercept, are penalized. Write
$ J(H)=min_v {norm(y-H v)^2+lambda norm(v)^2}, quad
 P=(I+frac(H H^tr,lambda))^(-1), quad r=P y . $
Here $r$ is the fitted residual. Our objective is the reduction in the penalized sum of squares when we append one column and refit every output coefficient. Since $J(H)=y^tr P y$, the rank-one inverse formula gives
$ G(z)=J(H)-J([H,z])=frac((r^tr z)^2,D(z)), quad D(z)=lambda+z^tr P z . $ <gain>
Equivalently, completing the square yields
$ D(z)=lambda+min_v {norm(z-H v)^2+lambda norm(v)^2}. $ <den>
Thus two columns with equal residual inner products can have different gains. The old features can explain one of the columns better, even after paying the penalty for that fit.

== 2.1. Two sets of completions

Let $S$ index the observed rows and $T$ its complement. We know $z_S$ and two scalar summaries of the unknown tail $x=z_T$. With $b=r_T$, these are
$ c=b^tr x, quad R=norm(x)^2 . $
Let $K_+$ contain all nonnegative columns with this summary. Given an input matrix $X$, we also consider
$ K_X={z in K_+ : z=(X w+beta one)_+ " for some real " w,beta}. $
Here $one$ is the all-ones column, and the positive part acts coordinatewise. A single affine function must account for every row. Its possible output vectors form a finite union of closed polyhedral cones, one linear image for each weak sign pattern. Both completion sets are therefore compact. For nonempty sets, write $U_+$ and $U_X$ for the respective maxima of $G$. The numerator is fixed at $C^2=(r_S^tr z_S+c)^2$. If $C=0$, every completion scores zero.

#cap(2)[The inference problem changes with the available information.]
#tab((1.24fr,2.23fr),
 [*Available data*],[*Question that the data support*],
 [$H,y,lambda$ and the summary],[How well could an arbitrary nonnegative completion score?],
 [Also $X$, with $w,beta$ hidden],[Could any compatible ReLU beat the competitor?],
 [Also $w,beta$],[How much does this particular column improve the fit?],
)
== 2.2. Exact comparisons

A candidate loses a tie if its original index is larger. Against an incumbent of gain $L$, the relevant existence test is $G>L$ for a candidate that loses ties and $G>=L$ for one that wins ties. A negative answer certifies elimination. We treat existence over the empty set as false and promise nonemptiness for approximation. Complexity statements use binary-encoded rational inputs, including $lambda$ and the squared norm $R$. The hidden weights may be real.

#pagebreak()
= 3. The worst-case cost of incomplete information

We first ask for a safe upper bound $B$ on the best gain compatible with the inputs. A one-sided factor $f(N)$ means $U_X<=B<=f(N)U_X$. This direction matters because an underestimate can discard the winner.

#statement[#emphlabel[Theorem 1 (linear gap).]There is a polynomial-time reduction from 3-SAT to instances with $N>=240$, $lambda=1$, and $H=[one,h]$, where $h$ is a binary ReLU feature on the given inputs. Every instance has an explicit low-scoring feasible completion, and
$ "satisfiable" => U_X>=1/12, quad "unsatisfiable" => U_X<=5/N. $
Both cases have $U_+>=1/12$. The input rows are distinct, $abs(X_(i j))<=3$, $0<y_i<5$, and $1/(8N)<=r_i<=1/2$. Only two activations, $(1,2)$, are observed. At fixed $R$, the attainable tail inner products contain an open interval around $c in (0.15,0.16)$.

The separation persists if the two observed values remain exact and we allow absolute errors of at most $eta=1/(10^7 N^4)$ in each of $c$ and $R$. In that case each maximum ranges over the enlarged set and uses the gain of each completion evaluated with its actual inner product and squared norm.]

== 3.1. What follows from the gap

#emphlabel[Without the inputs.]Take two formulas of the same size, one satisfiable and one unsatisfiable. For example, repeat a clause with three copies of a positive literal, then replace just one clause by three copies of its negation. Only the clause rows of $X$ change in the construction below. The old features, labels, summary, and competitor column agree. Any rule that cannot see $X$ and is safe on both instances overestimates $U_X$ by a factor of at least $N\/60$ on the second, even with unlimited computation.

#emphlabel[With the inputs.]A polynomial-time one-sided $o(N)$ approximation would eventually return less than $1\/12$ on every unsatisfiable instance and at least $1\/12$ on every satisfiable one. Brute force handles the finitely many smaller sizes. Hence no such algorithm exists unless P = NP. For a two-sided guarantee $U_X/f<=B<=f U_X$, this argument excludes only $o(sqrt(N))$, by comparison with $1/sqrt(N)$.

#emphlabel[A matching upper bound.]Suppose the summary is exact, $K_X$ is nonempty, and every row of $H$ has squared norm at most two. For $lambda=1$ and $E=norm(z_S)^2+R$, the inequality $norm(H)_2^2<=norm(H)_"F"^2<=2N$ gives
$ C^2/(1+E) <= U_X <= U_+ <= frac(C^2,1+E/(1+2N)) <= (1+2N)U_X . $
This gives the optimal worst-case order for a one-sided bound unless P = NP. With a fixed penalty $alpha$ on a *mean* squared loss, the sum formulation has $lambda=N alpha$. The same argument gives the constant factor $1+2/alpha$. The linear gap depends on the penalty scale.

#pagebreak()
= 4. Encoding a formula in the input rows

The reduction exploits two four-vectors. Both $(2,0,0,0)$ and $(1,1,1,1)$ have squared norm four and inner product six with $(3,1,1,1)$. A constant fits the second vector exactly. On the first, the best constant leaves squared error three. We repeat this discrepancy across many groups of rows, all controlled by one parameter $t$. A high gain will require $t$ close to $+1$.

== 4.1. Parameters and rows

Take a 3-CNF formula with $d>=1$ variables and $m$ clauses. Remove unused variables and renumber the others. Set $k=d+1$, $M=8+4k+m$, and $N=5M$, adding tautological clauses if necessary to ensure $M>=48$. We allow repeated literals. Write the unknown ReLU weights as
$ (u,s,a,e,f_1,f_2), quad s=(w_1,dots,w_d,t), $
with bias $beta$. The two observed inputs are zero and the unit vector along coordinate $u$. Their positive outputs, one and two, force $beta=u=1$.

Consequently any desired preactivation $b_0+v^tr(s,a,e,f_1,f_2)$ is obtained with the input row $(b_0-1,v)$. Table 3 specifies the rows this way. A positive literal on variable $j$ contributes $ell=w_j$ and a negative one contributes $ell=-w_j$. In every row marked with an asterisk, add $theta_i e$ to the displayed expression, where $theta_i=i/(N+1)$ for global row index $i in {1,dots,N}$.

#cap(3)[Inputs specified by preactivation and the prescribed ridge residual.]
#tab((1.34fr,.49fr,1.97fr,1.03fr),
 [*Row type*],[*Count*],[*Preactivation*],[*Residual*],
 [Observed],[2],[$beta, beta+u$],[$1/4-c, 3/8$],
 [Auxiliary],[4],[$a,-a,e,-e$],[$1/2$ each],
 [Free],[2],[$f_1,f_2$],[$1/8$ each],
 [Variable bounds\*],[$2k$],[$s_j-1,-s_j-1$],[$delta$ each],
 [Clauses\*],[$m$],[$t-2-ell_1-ell_2-ell_3$],[$delta$ each],
 [Variable values\*],[$2k$],[$(1+s_j)/k,(1-s_j)/k$],[$delta$ each],
 [Switch groups\*],[$4M$],[$(3-t)/2+a$ once and#linebreak()$(1+t)/2+a$ three times per group],[$delta (3,1,1,1)$ per group],
)
There is a pair of each type for every $j=1,dots,k$, including the switch coordinate. There are $M$ rows outside the switch groups. Only the clause rows depend on the literals. The marked rows have distinct entries in $(0,1)$ along coordinate $e$. The other eight rows are distinct and have entries in ${-1,0,1}$ there. Every input coordinate has magnitude at most three.

== 4.2. Summary and scales

Choose
$ delta=frac(1,8N), quad tau=frac(1,10^4 N^4), quad eta=tau/1000, $
$ c_0=delta(2+6M), quad c=c_0+frac(7tau,40), quad R=4/k+4M+tau^2. $
All input entries and summary values have polynomial bit length. The small free outputs will place the inner product strictly inside its attainable range.

#pagebreak()
= 5. The two completions and a common competitor

Let $h=(X_(dot.c,a))_+$ be the positive part of input coordinate $a$. This old feature equals one on the switch groups and on the auxiliary row with preactivation $a$. It vanishes elsewhere. Set $H=[one,h]$ and $y=(I+H H^tr)r$, with $r$ as in Table 3. This choice of $y$ makes the fitted residual exactly $r$.

Since $c_0=0.15+1/(20M)$, we have $0.15 < c < 0.16$ and $delta<=r_i<=1/2$. Moreover,
$ sum_i r_i < 5/8+2+1/4+frac(7M,8N)=3.05, quad h^tr r=1/2+frac(6M,8N)=0.65 . $
It follows from $y_i=r_i+sum_j r_j+h_i h^tr r$ that every label is positive and smaller than five.

== 5.1. Constructing compatible activations

Set $a=e=0$, take each $s_j$ in ${-1,1}$ and choose the two free outputs as $p_1=(3tau)/5$, $p_2=(4tau)/5$. All variable bounds have zero output. For $t=-1$, every clause preactivation is $-3-ell_1-ell_2-ell_3<=0$. Taking all signs negative therefore gives a feasible completion for every formula. For $t=1$, a clause has zero output exactly when at least one literal is true. Thus a satisfying assignment makes every clause output zero in the second mode.

#cap(4)[One switch group. The last column is the minimum squared error over all constants.]
#tab((.74fr,1.3fr,1fr,1.2fr,.98fr),
 [*Switch*],[*Output*],[*Squared norm*],[*Weighted sum*],[*Fit error*],
 [$-1$],[$(2,0,0,0)$],[4],[6],[3],
 [$+1$],[$(1,1,1,1)$],[4],[6],[0],
)
The weighted sum uses $(3,1,1,1)$ before multiplying by $delta$. Each variable pair contributes $2/k$ to the sum and $4/k^2$ to the squared norm. The squared norm is $4/k+4M+tau^2=R$ and the tail inner product is $delta(2+6M)+(p_1+p_2)/8=c$ in both modes. The full inner product is $C=(1/4-c)+2(3/8)+c=1$.

Holding $t=-1$ and the Boolean assignment fixed, vary the two free outputs along the nonnegative quarter circle of radius $tau$. At the same squared norm, the tail inner product spans
$ [c_0+tau/8, c_0+frac(sqrt(2)tau,8)]. $
The target lies more than $eta$ from either endpoint since $sqrt(2)/8-7/40>1/1000$. This interior margin shrinks with $N$.

== 5.2. A high gain and an attainable threshold

For a satisfying assignment with $t=1$, use $v=(0,1)$ in the variational formula for $D$. The switch groups fit exactly. The observed rows cost five and the auxiliary row with feature $h=1$ costs one. Including the two penalties gives $D<=8+4/k+tau^2 < 12$. For an arbitrary formula, choose any assignment with $t=1$ and overwrite all clause outputs with zeros. The resulting nonnegative column has the required summary and the same bound on $D$. It need not be realizable by a single ReLU.

A known rival $z^star=(X_(dot.c,u)-1/2)_+$ has value $1/2$ only on the second row, since every tail row has $b_0<=3/2$. Its score $(3/8)^2/(4+P_(22))$ lies in $[9/320,9/256]$, strictly between $5/N$ and $1/12$.

#pagebreak()
= 6. Why real weights cannot evade the gap

To complete the proof of Theorem 1, consider any real weights consistent with the two observed outputs and with
$ abs(r_T^tr z_T-c)<=eta, quad abs(norm(z_T)^2-R)<=eta . $
We first use the residual inner product to control all violations of the auxiliary, variable, and clause constraints. We then use the squared norm to recover a Boolean assignment.

== 6.1. Controlling the constraints

Write $A=abs(a)+abs(e)$, let $V$ be the sum of the activations on the variable-bound and clause rows, and put $p=p_1+p_2$ for the sum of the two free outputs. The four auxiliary outputs sum to $A$. For every variable pair, the terms in $s_j$ cancel before taking positive parts. For each switch group the terms in $t$ cancel in the weighted sum. As the positive part dominates its argument and the residuals are positive,
$ r_T^tr z_T >= c_0+A/2+delta(6M a+B e)+delta V+p/8. $
Here $B$ is the sum of the $theta_i$ on the variable-value rows and switch groups, using weights one on the former and $(3,1,1,1)$ on each group. Thus $0<=B<=2k+6M < 2N$. Since also $6M < 2N$, the possibly negative term $delta(6M a+B e)$ is at least $-A/4$. Hence
$ A/4 +delta V+p/8 <= frac(7tau,40)+eta < tau . $
In particular, $A<=4tau$, $V<=8N tau$, and $p<=8tau$. Clip $s$ to $[-1,1]^k$ to obtain $overline(s)$. The two bound rows for each coordinate imply
$ abs(s_j-overline(s)_j)<=V+abs(e)<=12N tau. $

== 6.2. Rounding the clipped values

Set $a=e=0$ and replace $s$ by $overline(s)$ for this comparison. Each variable-value or switch output changes by at most $16N tau$ because the positive part is 1-Lipschitz. Every new value is in $[0,2]$, so its square changes by at most $16N tau(4+16N tau)<=80N tau$. The other tail rows originally contributed at most
$ (A+V+p)^2 <= (20N tau)^2 <= N^2 tau $
to the squared norm. The clipped pairs contribute $(2+2 overline(s)_j^2)/k^2$ each, and the clipped groups contribute $3+overline(t)^2$ each. Comparing their sum with the lower bound $R-eta$ yields
$ 2/k^2 sum_(j=1)^k (1-overline(s)_j^2) + M(1-overline(t)^2) <= 82 N^2 tau . $
Each term is nonnegative. Since $1-abs(x)<=1-x^2$ for $abs(x)<=1$, every clipped coordinate lies within $41 k^2 N^2 tau<=0.0041$ of a sign. Before clipping, the distance is less than $0.01$.

If $t$ rounds to $+1$ on an unsatisfiable formula, some clause has preactivation at least $2-4(0.01)-4tau>8N tau$, contradicting the bound on $V$. Thus $t$ rounds to $-1$. Every switch group lies within $0.01$ per entry of $(2,0,0,0)$ and at distance at least $sqrt(3)-0.02$ from the constant vectors. Both old features are constant on each group, so $D>=1+2M$. The full inner product lies in $[1-eta,1+eta]$, giving $G < 1/M=5/N$. #qed

#pagebreak()
= 7. Exact comparisons with real hidden weights

#statement[#emphlabel[Theorem 2 (threshold complexity).]Given rational data and an exact summary, deciding whether there exists $z in K_X$ with $G(z)>L$ is NP-complete. The same holds for $K_+$ and for the weak comparison $G(z)>=L$. The threshold may be the score of an explicitly supplied feasible competitor. The corresponding universal elimination problems are coNP-complete.]

Theorem 1 gives hardness for the ReLU model with a strict gap. Section 9 proves hardness for the nonnegative model. The issue in proving membership in NP is that a feasible completion need not have rational entries. For example, a single unobserved row with zero residual and squared norm two forces the nonnegative tail to equal $sqrt(2)$. We give a discrete certificate that leaves at most two real variables for the verifier.

== 7.1. Reducing to a face

In the ReLU case, take a rational basis matrix $U$ for the column space of $[X,one]$ and write the preactivations as $U xi$. Guess a weak sign for each row, allowing either choice at zero. Keep the corresponding closed half-space and use the linear output on the nonnegative side and zero on the other. Add the observed-row equalities and the tail inner product. This gives a rational polyhedron $cal(P)$ and a linear map $x=J xi$ for the tail. In the nonnegative case, check $z_S>=0$ and take $xi=x$, $J=I$, with $x>=0$ and $b^tr x=c$.

Neither polyhedron contains a line. In the ReLU case any line direction must lie in the kernel of the full-column-rank matrix $U$. The image $J cal(P)$ is polyhedral and its intersection with the prescribed sphere is compact. In any sign pattern admitting a winning completion, a minimizer of $D$ exists and wins, since the numerator is fixed. This remains true for a feasible comparison with $C=0$.

Among the minimizers in this pattern choose $xi_*$ with as many tight inequalities as possible. Guess their indices. Parameterize these equalities and the original equalities as $xi=xi_0+V v$, with $V$ of full column rank. All remaining inequalities are strict at $xi_*$.

#emphlabel[Injectivity on the chosen face.]The matrix $A=J V$ has full column rank. Otherwise some $w!=0$ satisfies $A w=0$. Moving in either direction along $V w$ preserves the output and every tight constraint. Since the polyhedron contains no line, at least one direction encounters a new constraint at a finite distance. The first contact gives another minimizer with more tight inequalities, a contradiction.

== 7.2. The remaining quadratic problem

Translate the origin of $v$ by rational linear algebra to obtain $x=x_c+A v$ with $A^tr x_c=0$. With no free coordinates, check the unique point directly. A negative $rho^2=R-norm(x_c)^2$ is infeasible, and zero leaves only the center. Otherwise the problem on this affine space has the form
$ v^tr B v=rho^2>0, quad B=A^tr A succ 0, quad D(v)=v^tr Q v+2g^tr v+d_0, $
with rational symmetric $Q$. At the chosen solution the ellipsoid has nonzero gradient and all remaining inequalities are slack. Hence $(Q-mu B)v=-g$ for some real multiplier $mu$.

#pagebreak()
= 8. A certificate for singular stationary points

== 8.1. Choosing a representative

Let $l$ be the number of free coordinates. Write $F(mu)=Q-mu B$. At the multiplier of the chosen solution, take a maximal independent set of rows of $F(mu)$ indexed by $I$ and call the resulting matrix $E$. The system is consistent, so $E v=-g_I$ and $F(mu)v=-g$ have the same solutions. The following two systems use the same bordered matrix $W(mu)$.
$ W(mu)=mat(B,E^tr;E,0), quad
 W(mu) mat(v_c;nu)=mat(0;-g_I), quad
 W(mu) mat(u;zeta)=mat(e_j;0). $

Since $B$ is positive definite and $E$ has full row rank, $W$ is nonsingular. The first system gives the point $v_c$ of smallest $B$-norm in the affine solution set, orthogonal to $ker E$ in the $B$ inner product. When $E$ has no rows, $W=B$. If $F$ is invertible, the center alone suffices. Otherwise choose a standard basis vector $e_j$ outside the row space of $E$. The second system gives a nonzero $u in ker E$, since $u=0$ would imply $E^tr zeta=e_j$.

The stationary affine space meets the ellipsoid in a possibly degenerate ellipsoid centered at $v_c$ with squared radius $rho^2-v_c^tr B v_c$ in the $B$ metric. On this intersection $D$ is constant. Indeed, $v^tr B v$ is fixed. On $F v=-g$, the remaining expression $v^tr F v+2g^tr v$ reduces to $g^tr v$, constant because $g$ is orthogonal to $ker F$.

#emphlabel[Claim.]In the singular case the line $v_c+alpha u$ contains a feasible minimizer. A zero radius gives $alpha=0$. In nullity one, both points at positive radius lie on the line, and we allow either sign of $alpha$. In higher nullity the positive-radius intersection is path connected. If it contained an infeasible point, a path from the chosen minimizer would first meet a remaining constraint at equality. That point would be feasible with the same objective and more tight inequalities. Thus the entire intersection is feasible, which proves the claim.

This argument uses the connected-set boundary principle of Beck and Pan #refs[3]. Choosing a maximally tight face is essential. On a unit sphere in three dimensions, minimizing $v_1^2+v_2^2+2v_3^2$ gives the equator. The constraint $v_1<=-1/2$ excludes both representatives on the second axis although an arc remains feasible.

== 8.2. Verification in the bit model

The certificate lists signs, tight rows, the branch, $I$, and, when needed, $j$. The verifier performs rational elimination and requires $det W!=0$. It constructs the candidate by Cramer's rule and tests the original linear constraints, the norm and the score comparison. The verifier also checks that all required denominators are nonzero. Every accepted point therefore witnesses a winning completion, regardless of how the indices were chosen. The preceding argument establishes completeness.

The common denominator and numerator determinants have degree at most $2l$ in $mu$. After multiplication by the squared denominator, each original quadratic test has degrees at most $4l$ in $mu$ and two in $alpha$. After clearing rational denominators, an order-$a$ determinant of affine entries with $b$-bit coefficients has coefficients bounded by $a! 2^a 2^(a b)$. Exact evaluation and interpolation therefore take polynomial bit time. Renegar's fixed-dimensional decision procedure #refs[4] handles the remaining two variables in polynomial time. #qed

#pagebreak()
= 9. Hardness without a realizability constraint

We next prove hardness for $K_+$. The old matrix has a penalized intercept and nonnegative rational entries, $lambda=1$, and only one observed row. The reduction encodes a graph in the old features and controls the error introduced by ridge regularization.

== 9.1. Encoding an adjacency matrix

Given a simple undirected graph with $n$ vertices and adjacency matrix $W$, ask whether it has a clique of size $k$, where $2<=k<=n$. Here $N=n+1$. Form $B$ with one column $e_i+e_j$ per edge and $n-degv(i)$ copies of $e_i$ for vertex $i$. Then $B B^tr=n I+W$ and $B$ has at most $n^2$ columns. Put
$ V=mat(one^tr B; B), quad epsilon=1/(8 n^2), quad H=[one,epsilon V], quad y=(I+H H^tr)one . $
Thus $r=one$. Observe $z_1=(2k)/n$, and require the remaining entries $x>=0$ to satisfy $one^tr x=k$ and $norm(x)^2=k$. Every indicator of a $k$-element set is feasible. The numerator $C^2=(k+(2k)/n)^2$ is fixed and positive.

Eliminating the intercept gives $P_0=I-(one one^tr)/(n+2)$. We chose the observed row so that $V^tr P_0 z=B^tr x$, since $((2k)/n+k)/(n+2)=k/n$. Eliminating the remaining columns gives
$ D=D_0-epsilon^2 Q(x), quad D_0=1+frac(4k^2,n^2)+k-frac(((2k)/n+k)^2,n+2), $
$ Q(x)=(B^tr x)^tr (I+epsilon^2 V^tr P_0 V)^(-1)B^tr x . $

There are $n^2$ ones in $B$ and at most two per column, so $norm(V)_"F"^2<=3n^2$. The spectral radius of $W$ is at most $n-1$, giving $norm(B^tr x)^2<=2n k$. Using $0 ≼ P_0 ≼ I$ and $1-(1+t)^(-1)<=t$ on each eigenvalue of $epsilon^2 V^tr P_0 V$ yields
$ 0<=n k+x^tr W x-Q(x)<=epsilon^2 dot.c 3n^2 dot.c 2n k<=6/64 . $

== 9.2. Separating the cases

Put $M=n k+k(k-1)$. A clique indicator gives $Q>=M-6/64$. In the absence of a $k$-clique, Motzkin and Straus #refs[5] give $x^tr W x<=k^2(1-1/(k-1))$, hence $Q<=M-k/(k-1)$. To see the bound directly, merge the mass of two nonadjacent positive coordinates onto the one with larger weighted neighbor sum. This never decreases the quadratic form. Repeat until the support is a clique and apply Cauchy–Schwarz to the remaining mass. The merging step bounds the quadratic form over the simplex and need not preserve the squared norm.

Set $D_*=D_0-epsilon^2(M-1/2)$. The minimum denominator is below $D_*$ if the graph contains a $k$-clique and above it otherwise. Both margins exceed $epsilon^2/4$, so $C^2/D_*$ separates the gains.

For a realizable competitor, let $x_0$ be any indicator with $k$ ones and $z_0$ the corresponding completion. Use $t z_0$, whose gain is $C^2/(t^(-2)+z_0^tr P z_0)$. Since $0<=Q(x_0)<=2 n k$ and $M<=2 n k$, the difference $D_*-z_0^tr P z_0=1+epsilon^2(Q(x_0)-M+1/2)$ lies in $(1/2,2)$. Rational bisection on $[1/2,2]$ matches the denominator to within $epsilon^2/8$ in polynomial bit time. Taking $X=I$ realizes this column. Together with Sections 7 and 8, this proves Theorem 2. #qed

#pagebreak()
= 10. Two rank restrictions that restore tractability

#statement[#emphlabel[Theorem 3 (fixed rank).]For fixed $d=rk[b,H_T]$, one can decide in polynomial bit time whether a completion in $K_+$ has denominator in any given rational interval, with either endpoint open or closed. The same holds for $K_X$ at fixed $d_X=rk[X,one]$. The polynomial degrees may depend on the fixed ranks.]

== 10.1. Testing both ends of a fiber

Choose a rational basis matrix $U$ with $d$ columns so that $b=U u$ and $H_T=U V$. The tail enters the denominator only through $w=U^tr x$ once the squared norm is fixed. Then $u^tr w=c$, and with $g=H_S^tr z_S$ and $A=H^tr H+lambda I$,
$ D=lambda+norm(z_S)^2+R-(g+V^tr w)^tr A^(-1)(g+V^tr w). $
For a proposed $w$, consider the fiber $F(w)={x>=0:U^tr x=w}$. We need to decide whether it contains a point of squared norm $R$ without keeping all the tail coordinates as variables. Two conditions suffice and both are necessary.

#emphlabel[Lower endpoint.]There exists $theta in RR^d$ such that $v=(U theta)_+$ satisfies $U^tr v=w$ and $norm(v)^2<=R$. Indeed, the minimizer of $norm(x)^2/2$ on a nonempty fiber satisfies the polyhedral first-order conditions. For some multiplier $theta$, $v-U theta>=0$ is complementary to $v>=0$, exactly the positive-part formula. This requires no strictly positive feasible point.

#emphlabel[Upper endpoint.]Either there is a nonzero $q>=0$ with $U^tr q=0$, or some $x' in F(w)$ supported on at most $d$ coordinates has $norm(x')^2>=R$. In the first case any nonempty fiber has unbounded norm. Test for this ray once by adding $one^tr q=1$ and solving a linear feasibility problem. Otherwise a nonempty fiber is bounded. A convex function attains its maximum on a polytope at some vertex. Any point with more than $d$ positive coordinates admits a two-sided nullspace perturbation on its support and cannot be a vertex.

Join the lower witness to a point of sufficiently large norm. Continuity gives the required equality. Enumerate all realizable sign patterns of $U theta$, including zeros. A fixed-dimensional hyperplane arrangement has polynomially many faces #refs[6]. Extend patterns one row at a time and discard infeasible prefixes using linear programming. Homogeneous strict inequalities can be scaled to unit margin. On each face the positive part is linear. Enumerating the upper witness support leaves at most $3d$ real variables and polynomially many tests of degree at most two. Apply #refs[4]. For $R=0$ check the zero tail directly. For $d=0$ the denominator is constant, so checking $c=0$ and feasibility of the prescribed norm suffices.

== 10.2. The rank of the inputs

Use the sign patterns of the basis for $[X,one]$ from Section 7. At fixed $d_X$ there are polynomially many faces. On each, the activations are linear in $d_X$ variables. The observed rows, moments, and denominator interval give linear or quadratic tests, so #refs[4] applies again. #qed

The construction of Theorem 1 has $rk[b,H_T]<=3$. Its nonnegative threshold problem is therefore tractable. Enforcing realizability introduces the growing input rank that the reduction exploits.

#pagebreak()
= 11. Screening an explicit pool during training

When the candidate weights are available, one may evaluate each feature directly. Theorems 1 and 2 impose no lower bound on the cost of that task. In practice, a loose but inexpensive upper bound may eliminate enough columns to justify its cost.

== 11.1. Reusing partial cross-products

Compute all candidate activations and the full inner product $C=r^tr z$ for each column. Keep the entire penalty but restrict the squared residual in the denominator to the rows in $S$. Then
$ D_S=lambda+min_v {norm(z_S-H_S v)^2+lambda norm(v)^2}<=D(z),
 quad G(z)<=C^2/D_S. $
The inequality holds for each trial coefficient vector before minimization. Discard a column only when its upper bound cannot beat the incumbent under the tie rule. Cache $H_S^tr z_S$ and add $H_T^tr z_T$ for surviving columns. The final solve uses the full ridge factorization. Both the prefix and full Cholesky factors admit incremental updates as columns are appended.

With $m$ candidates, $p$ old columns, $s=abs(S)$ rows in the prefix, and $l$ survivors including the initial candidates scored in full, the number of multiply-adds for cross-products falls from $m N p$ to $m s p+l(N-s)p$ in the absence of fallback. Activation, triangular solves, screening, factorization, and data movement still cost time. The inequality above is exact over the reals. A floating-point margin alone cannot certify every close comparison.

== 11.2. Paired measurements

We used four UCI regression datasets with four seeds each, 128 initial random hidden units, and $lambda=1$. The initial design also included an intercept and the inputs. Each of eight steps drew a fresh pool of 256 candidates. All methods shared the initial state and pool sequence. We used the first eighth of the rows and scored four candidates with the highest bounds to set the incumbent. After one warm-up, we ran three repetitions in randomized order on a single CPU thread and took median cumulative times at each checkpoint. If more than half the pool survived after the four initial evaluations, we processed the whole pool again.

#cap(5)[Eight-step time of prefix reuse divided by the comparator time, then median over 16 pairs. The last column counts lower, equal, and higher held-out MSE for reuse at the same time budget.]
#tab((2.8fr,.68fr,.98fr),
 [*Comparator*],[*Time ratio*],[*Win / tie / loss*],
 [Faster of full batch and blocks of 64],[0.730],[11 / 0 / 5],
 [Same prefix bound, without reuse],[0.932],[3 / 10 / 3],
 [Frozen ranking followed by a full refit],[1.590],[10 / 0 / 6],
 [Refitted gain on the top eight frozen scores],[1.408],[7 / 0 / 9],
)
The budget for each pair was the time for eight frozen-ranking steps. We replayed the last completed checkpoint within budget. Timing covered the initial ridge fit, activation, selection, and updates. It excluded loading, parameter sampling, construction of the initial features, and validation.

Prefix reuse matched the full-batch choice in all 128 steps. The timed code used double precision and a heuristic margin. The savings came from screening and reuse, without computing $U_X$. At equal time, reuse lost to the top-eight method in nine of sixteen pairs. The four datasets and short trajectories give no basis for a general training-speed or predictive advantage.

#pagebreak()
= 12. Related work and scope

== Forward selection and safe screening

Xie and Deng #refs[1] give the equivalent marginal improvement for greedy sparse ridge regression. Their mean-loss penalty must be multiplied by $N$ to obtain our $lambda$. Akhtar, Tanveer, and Arshad #refs[2, Eq. (10)] freeze the previous readout when scoring candidates and refit after selection. That score has denominator $lambda+norm(z)^2$. Table 1 illustrates how the choice of optimization variables affects ranking. Atamtürk and Gómez #refs[7] use relaxations to screen variables for global sparse regression. Here the old columns are fixed and the decision concerns a single addition.

== ReLU verification and quadratic optimization

Sälzer and Lange #refs[8] study reachability in restricted networks. Froese and coauthors #refs[9, 10] establish hardness results for verification and approximation of a network maximum. The proof of Corollary 5.5 in #refs[10] distinguishes positive from nonpositive maxima. In Theorem 1 both instances admit a specified positive-gain completion. For exact summaries the fixed inner product and squared norm leave only the ridge denominator to separate the optima. The gap has the same order as a universal spectral bound under the stated row and penalty conditions.

Beck and Pan #refs[3, proof of Theorem 3.1] use paths of minimizers to reach a new active boundary. Rontsis, Goulart, and Nakatsukasa #refs[11] study norm-constrained quadratic optimization with linear inequalities, including singular trust-region subproblems. Our certificate uses this geometry to handle the activation map and control the bit length of a verification problem. Fixed-dimensional real algebraic decision #refs[4] applies after the reduction. Bienstock, Del Pia, and Hildebrand #refs[12] explain the distinction between few quadratic constraints and arbitrarily many additional linear inequalities.

Han, Li, and Li #refs[13] give algorithms for fixed-rank nonnegative principal component analysis. Section 10 retains an additional linear equality and a shift from the observed rows, and tests both endpoints of a norm range. Enumerating activation patterns at fixed input dimension has precedent in shallow-network training #refs[14].

== Direct input features and normalization

The gap also survives adding suitably scaled input columns. Take $tilde(X)=X/(10N)$ in Theorem 1, multiply the corresponding ReLU weights by $10N$, and set $tilde(H)=[H,tilde(X)]$ and $tilde(y)=(I+tilde(H)tilde(H)^tr)r$. The compatible activations and residual are unchanged. There are $k+5 < N$ input coordinates bounded by three before scaling. Thus $norm(tilde(X))_"F"^2<=9/100$, giving
$ I+H H^tr ≼ I+tilde(H)tilde(H)^tr ≼ 1.09(I+H H^tr). $
Inverting shows that the gain increases by a factor between one and 1.09. This extension allows rescaling and does not cover standardizing every input column to unit variance.

== Limits of the information model
A stored summary may be all that remains of a previously generated column. In that setting the upper bound protects against every compatible completion. During ordinary training the weights are often available and exploiting them may be cheaper than optimizing over all completions. Theorem 1 says nothing about the frequency of hard instances under random sampling.

Which additional statistics improve worst-case screening at low cost? The reduction also leaves open what happens with fixed relative errors in both summaries or a uniform bound on candidate weight norms.

#pagebreak()
= References

#let refentry(i,url,body) = block(above:9pt,below:9pt,width:100%)[
  #set text(size:10.7pt)
  #set par(leading:.51em,justify:false)
  #grid(columns:(26pt,1fr),[ #text(fill:teal,weight:650)[\[#i\]] ],[#link(url,body)])
]
#refentry(1,"https://doi.org/10.1137/19M1245414")[W. Xie and X. Deng. Scalable algorithms for the sparse ridge regression. _SIAM Journal on Optimization_ 30, 3359–3386, 2020. Algorithm 2, p. 3370.]
#refentry(2,"https://arxiv.org/abs/2608.28267")[M. Akhtar, M. Tanveer and M. Arshad. Residual-guided randomized neural networks. arXiv:2608.28267, 2026. §IV-B, equations (10)–(11).]
#refentry(3,"https://optimization-online.org/wp-content/uploads/2017/02/5872.pdf#page=16")[A. Beck and D. Pan. A branch and bound algorithm for nonconvex quadratic optimization with ball and linear constraints. _Journal of Global Optimization_, 2017. See the proof of Theorem 3.1 in the linked preprint, pp. 16–17.]
#refentry(4,"https://doi.org/10.1016/S0747-7171(10)80003-3")[J. Renegar. On the computational complexity and geometry of the first-order theory of the reals. Part I. _Journal of Symbolic Computation_ 13, 255–299, 1992.]
#refentry(5,"https://doi.org/10.4153/CJM-1965-053-6")[T. S. Motzkin and E. G. Straus. Maxima for graphs and a new proof of a theorem of Turán. _Canadian Journal of Mathematics_ 17, 533–540, 1965.]
#refentry(6,"https://doi.org/10.1137/0215024")[H. Edelsbrunner, J. O’Rourke and R. Seidel. Constructing arrangements of lines and hyperplanes with applications. _SIAM Journal on Computing_ 15, 1986.]
#refentry(7,"https://proceedings.mlr.press/v119/atamturk20a.html")[A. Atamtürk and A. Gómez. Safe screening rules for $ell_0$-regression from perspective relaxations. _ICML_, PMLR 119, 421–430, 2020.]
#refentry(8,"https://arxiv.org/abs/2203.07941")[M. Sälzer and M. Lange. Reachability in simple neural networks. arXiv:2203.07941v4, 2023.]
#refentry(9,"https://proceedings.mlr.press/v291/froese25a.html")[V. Froese, M. Grillo and M. Skutella. Complexity of injectivity and verification of ReLU neural networks. _COLT_, PMLR 291, 2188–2189, 2025. Extended abstract.]
#refentry(10,"https://arxiv.org/pdf/2509.22849#page=17")[V. Froese, M. Grillo, C. Hertrich and M. Stargalla. Parameterized hardness of zonotope containment and neural network verification. arXiv:2509.22849v3, 2026. Corollary 5.5.]
#refentry(11,"https://doi.org/10.1007/s10107-021-01617-2")[N. Rontsis, P. J. Goulart and Y. Nakatsukasa. An active-set algorithm for norm constrained quadratic problems. _Mathematical Programming_ 193, 447–483, 2022.]
#refentry(12,"https://arxiv.org/pdf/2011.08347#page=2")[D. Bienstock, A. Del Pia and R. Hildebrand. Complexity, exactness, and rationality in polynomial optimization. arXiv:2011.08347v5, 2022. §1, pp. 2–3.]
#refentry(13,"https://optimization-online.org/wp-content/uploads/2026/01/Polynomial_04_21-1.pdf#page=25")[S. Han, L. Li and Y. Li. A geometric perspective on polynomially solvable convex maximization. 2026. §6.1.1, Proposition 12 and Corollary 2, linked manuscript.]
#refentry(14,"https://mlanthology.org/iclr/2018/arora2018iclr-understanding/")[R. Arora, A. Basu, P. Mianjy and A. Mukherjee. Understanding deep neural networks with rectified linear units. _ICLR_, 2018.]

== Data and reproducibility
#note[Table 5 uses four datasets from the UCI Machine Learning Repository under #link("https://creativecommons.org/licenses/by/4.0/")[CC BY 4.0]. We standardized features and targets using training statistics. The data sources are #link("https://doi.org/10.24432/C5PK67")[Yeh, Concrete Compressive Strength (1998)], #link("https://doi.org/10.24432/C56S3T")[Cortez et al., Wine Quality (2009), white wine only], #link("https://doi.org/10.24432/C5002N")[Tfekci and Kaya, Combined Cycle Power Plant (2014), first sheet], and #link("https://doi.org/10.24432/C5W894")[Fanaee-T, Bike Sharing (2013), hourly observations]. For Bike Sharing we removed the row identifier, date, and both component counts. The accompanying archive includes the checkpoint records, verification scripts, and benchmark code.]

== Contributions and disclosure
#note[An internal research discussion suggested the weights $(3,1,1,1)$ and auxiliary constraints in the positive-residual construction. The present argument combines them with free outputs, perturbation estimates, and a finite certificate for exact comparisons. Generative AI assisted with derivations, literature searches, drafting, computation and Lean proofs. The accompanying Lean code verifies the score gap in Theorem 1 for the normalized rows of Table 3, the matching order bound and the real-arithmetic screening rule. The complexity classifications and floating-point implementation remain outside this formalization. The manuscript has not undergone external peer review.]
