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
#emphlabel[Abstract.]When a feature enters a ridge regression, refitting the existing coefficients can change which candidate wins. We bound the gain from a new rectified linear unit (ReLU) when only some activations are observed. The remaining entries are summarized by their inner product with the residual and their squared norm. Allowing arbitrary nonnegative completions can inflate the sharp upper bound by a factor linear in the sample size $N$. Even with the input matrix, a polynomial-time algorithm guaranteeing a one-sided $o(N)$ factor would imply P = NP. The construction uses two penalized existing features, strictly positive residuals, bounded labels, and a feasible candidate on both sides of the gap. A spectral bound matches the order of the gap. We give NP-completeness results for exact comparisons and polynomial-time algorithms under two different rank restrictions. The hardness results concern hidden candidate parameters. For explicit pools we give a rational certificate for the selected index under label and activation errors. A second test decides strict leadership under label changes after refitting. We characterize when a fixed shortlist passes a strict exclusion test. On one laptop GPU, dynamic screening lost to full scoring even with precomputed survivor lists. Partial recovery cut restart costs without a consistent advantage over full scoring.
]
#v(13pt)

= 1. Why a refit can change the winner

In forward selection we can discard a feature if its best possible gain falls below the current record. How much do we need to know to do this safely?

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

This example raises two distinct questions. How much does a bound improve when it uses the geometry of the input rows? How hard is it to compute that improvement when the parameters that generated the feature are hidden? We answer both in the worst case and return to explicit feature pools in Sections 11–15.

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

== 11.2. Paired CPU measurements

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

Prefix reuse matched all 128 full-batch choices in double precision with a heuristic margin. It never computed $U_X$. At equal time it lost to the top-eight method in nine of sixteen pairs. The CPU timing advantage over full scoring reversed on a GPU under both factorization policies we tested (Appendix A).

#pagebreak()
= 12. Certifying a decision after a floating-point fit

The timing experiment in Section 11 used a tolerance. We now ask a different question. Can an independent checker accept a particular winner even if the numerical solver gives no error guarantee? It suffices to exhibit a fit for the winner and a lower bound on the loss of each rival. The fits and bounds can come from different algorithms.

== 12.1. A lower bound from any vector

Write $F_(z)(w,a)$ for the augmented loss with old coefficients $w$, new coefficient $a$ and residual $u=y-H w-a z$. Specifically, $F_(z)(w,a)=norm(u)^2+lambda(norm(w)^2+a^2)$. For any real vector $b$ of length $N$, define
$ L_(z)(b)=2y^tr b-norm(b)^2-(norm(H^tr b)^2+(z^tr b)^2)/lambda . $
Expanding squares gives the exact primal–dual gap
$ lambda (F_(z)(w,a)-L_(z)(b)) = lambda norm(u-b)^2 + norm(H^tr b-lambda w)^2 + (z^tr b-lambda a)^2 . $
Thus $L_(z)(b)$ bounds every refit from below. At $b=u$ the last two squares divided by $lambda$ bound the excess loss using only the errors in the normal equations. This is the strong convexity estimate for ridge regression. The identity also allows a cheaper, freely chosen $b$.

#statement[#emphlabel[Theorem 4 (decision certificate).]Fix a proposed winner $j$, a fit $(w,a)$ for it and a vector $b_i$ for each rival $i$. Put $g_i=L_(z_i)(b_i)-F_(z_j)(w,a)$. If every $g_i$ is positive, allowing zero only when $j<i$, the index $j$ wins after all output coefficients are refitted.]

The optimal loss for $j$ is at most its exhibited loss. Every rival's optimal loss is at least its exhibited lower bound. These two inequalities preserve the specified tie rule. Exact optimal coefficients and their residuals make all the bounds tight, so the certificate also covers true ties. #qed

== 12.2. Selective recovery

The reference implementation first proposes a dual vector using the old residual with a correction on a subset of rows. Promising candidates receive a full floating-point refit. We recompute the loss and dual values exactly on stored rational inputs. If the best exhibited loss decreases, a rival already eliminated against it stays eliminated, subject to the index rule. Unresolved comparisons can use exact rational refits. The checker then validates every rival against the final winner. A solver failure can cost time without invalidating the test.

This use of duality follows a standard approach to regularized objectives #refs[15]. Gap Safe methods screen variables in sparse models #refs[16]. Our decision compares separately augmented models, each with its own dual vector.

#pagebreak()
= 13. What survives a change in the data?

A decision can be reliable at the stored inputs but fragile under measurement or rounding errors. We first keep the witnesses of Theorem 4 fixed. Write $u=y-H w-a z_j$ and let $d$ change the labels with $abs(d_k)<=r$ independently for each row.

== 13.1. A sharp test for fixed witnesses

#statement[#emphlabel[Theorem 5 (label box).]For a fixed rival $i$, the smallest value of the certificate margin over the label box is
$ g_i-2r norm(b_i-u)_1-N r^2 . $
Testing these adjusted margins with the same tie rule is necessary and sufficient for these witnesses to work throughout the box.]

Changing $y$ to $y+d$ adds $2(b_i-u)^tr d-norm(d)^2$ to the margin. Each term is minimized by taking $d_k$ at the endpoint opposite the sign of $(b_i-u)_k$. Either endpoint works at zero. The minimizing corner may depend on the rival. #qed

A failed test leaves open whether the index changes. Even the incumbent's optimal fit can move substantially when the labels change. Section 14 allows that movement.

== 13.2. Errors in the candidate columns

Suppose every entry of column $z_i$ may also change by up to $t_i>=0$. Keep $H$ and $lambda$ fixed. With $gamma=abs(a)t_j$ and $h_i=t_i norm(b_i)_1$, subtract a further
$ 2 gamma (norm(u)_1 + N r)+ N gamma^2 + (2 abs(z_i^tr b_i)h_i+h_i^2)/lambda $
from the margin in Theorem 5. Passing the resulting test suffices for the joint box.

Indeed, the winner's residual changes by at most $gamma$ per entry in addition to the label shift. Expanding the squares bounds the extra primal loss by the first two terms. On the dual side, the dot product with the rival changes by at most $h_i$, giving the last term. This combination can be conservative. The ReLU map is 1-Lipschitz, so a certified preactivation error also bounds the output error. Earlier work treats dictionary perturbations in sparse screening #refs[17].

== 13.3. What is checked

Multiplying all margins by $lambda>0$ removes division. The Lean checker evaluates these comparisons over rationals and proves the accepted conclusion over real perturbations and real refits. It takes the error radii as inputs. A separate calculation must justify those radii for any chosen data pipeline. The guarantee does not assume that a particular matrix kernel implements a rounding model.

#pagebreak()
= 14. Strict leadership after reoptimization

What if the certificate in Section 13 fails? With fixed columns a second test decides whether the incumbent retains a *strict* lead throughout a label box. Unlike the previous test, this calculation can require exact auxiliary solves for the entire pool.

== 14.1. Reducing a pair to linear forms

Let $P$ be as in Section 2. For an incumbent and a rival write $f=P z_j$, $g=P z_i$, $A=D(z_j)$ and $B=D(z_i)$. By symmetry, their scores at labels $x$ are $(f^tr x)^2/A$ and $(g^tr x)^2/B$. Negate $f$ if necessary to make $f^tr y>=0$. Write
$ m(v)=v^tr y-r norm(v)_1 . $
This is the smallest $v^tr x$ over the box. When $m(f)<=0$, some point of the box makes the incumbent's score zero, which rules out strict leadership against any rival. Otherwise $f^tr x$ is positive everywhere.

#statement[#emphlabel[Theorem 6 (ratio certificate).]Suppose $m(f)>0$. For $t>=0$, check $m(t f+g)>=0$ and $m(t f-g)>=0$. If also some point $x_*$ in the box satisfies $abs(g^tr x_*)=t f^tr x_*$, the incumbent beats this rival strictly throughout the box if and only if $A t^2<B$.]

The two linear tests give $abs(g^tr x)<=t f^tr x$ everywhere. Equality at the supplied point shows that the maximum absolute ratio equals $t$. Squaring and comparing the two gains proves both directions. When the scalar comparison fails, $x_*$ gives a tie or a reversal. A tie may preserve the original index. #qed

== 14.2. Finding a witness with rational arithmetic

Start at $t=0$. For each sign $s$ in $\{-1,1\}$, maximize $(s g-t f)^tr x$ by taking each coordinate at the endpoint selected by its coefficient. Take the better of the two corners. If the maximum is zero, both linear tests pass and this corner attains equality. Otherwise replace $t$ with $abs(g^tr x)/(f^tr x)$ at that corner.

This is a finite fractional-programming iteration #refs[18]. Each update increases $t$ strictly. After one update it is an attained corner ratio, so subsequent maxima cannot be negative. Finitely many corner ratios imply termination. Our code checks the inequalities and the attaining point again. The Lean theorem checks their mathematical implication. The search loop itself is outside the formalization.

#pagebreak()
= 15. A near tie and a numerical audit

== 15.1. A score difference can be a poor measure of stability

Fit a penalized constant to labels $(2,1)$ at $lambda=1$. Compare $(1,0)$ and $(1,t)$ for $t=2^(-55)$. Their exact gains differ by about $6.66 times 10^(-18)$ in favor of the second column. Both gains round to the same binary64 number. Yet the winner can survive a substantial change in either label.

#statement[#emphlabel[Two-row result.]For every pair of labels $(x,y)$ with $abs(x-2),abs(y-1)<=1/4-10^(-16)$, the second column strictly wins. At $(9/4,3/4)$ the first column strictly wins.]

For a column $(1,s)$, completing squares in the two output coefficients gives a gain of $(q+s u)^2/(3(5-2s+2s^2))$, where $q=2x-y$ and $u=2y-x$. The second column wins exactly when
$ 2q(q+5u) + t(5u^2-2q^2)>0 . $
Throughout the smaller box $2<=q<=4$ and $q+5u=3(3y-x)>=12 times 10^(-16)$. The positive term dominates even $32t$. At the specified corner $q+5u=0$ and the remaining term is negative. Lean proves both comparisons from the original squared loss, with refitting. This brackets the critical radius to within $10^(-16)$.

== 15.2. Auditing the checker on stored inputs

We also ran a small one-step audit, separate from Table 5. Each trial used 96 standardized training rows, an intercept and raw input columns as the old features, 16 fresh ReLUs and $lambda=1$. For each ReLU we recomputed the exact activation from the stored standardized inputs, weights and bias. The maximum discrepancy per candidate supplied its radius $t_i$. The label radius was $2^(-20)$ in standardized units.

#cap(6)[Four seeds per source. Skips count avoided full floating-point candidate refits. The last column counts accepted joint certificates.]
#tab((1.95fr,.9fr,.8fr,1fr,1.05fr),
 [*Source*],[*Pool total*],[*Skips*],[*Full fits*],[*Accepted*],
 [Concrete],[64],[46],[18],[4 / 4],
 [White wine],[64],[41],[23],[4 / 4],
 [Power plant],[64],[41],[23],[4 / 4],
 [Bike sharing],[64],[38],[26],[4 / 4],
)
All winners agreed with direct binary64 refits. No exact refit was needed. The Lean executable accepted all 16 certificates. The reference selector still checks every rival. Median time was 30.77 ms versus 0.73 ms for direct numerical refits. These single-run figures exclude data preparation, activation-error estimation and Lean replay. The audit establishes reliability on these inputs and offers no speed advantage.

#pagebreak()
= 16. Related work and scope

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

#refentry(15,"https://jmlr.org/papers/v14/shalev-shwartz13a.html")[S. Shalev-Shwartz and T. Zhang. Stochastic dual coordinate ascent methods for regularized loss minimization. _JMLR_ 14, 567–599, 2013.]
#refentry(16,"https://proceedings.mlr.press/v37/fercoq15.html")[O. Fercoq, A. Gramfort and J. Salmon. Mind the duality gap: safer rules for the Lasso. _ICML_, PMLR 37, 333–342, 2015.]
#refentry(17,"https://arxiv.org/abs/1812.06635")[C. F. Dantas and R. Gribonval. Stable safe screening and structured dictionaries for faster $ell_1$ regularization. arXiv:1812.06635v3, 2019.]
#refentry(18,"https://doi.org/10.1287/mnsc.13.7.492")[W. Dinkelbach. On nonlinear fractional programming. _Management Science_ 13, 492–498, 1967.]
#refentry(19,"https://arxiv.org/abs/cs/0204046")[R. Fagin, A. Lotem and M. Naor. Optimal aggregation algorithms for middleware. _Journal of Computer and System Sciences_ 66, 614–656, 2003. Threshold algorithm.]

#pagebreak()
= Verification and reproducibility

== What Lean checks

The accompanying source uses Lean 4.33.1 and a pinned mathlib revision. The verification log lists the declarations audited for axiom dependencies. The following distinctions matter when interpreting these checks.

#emphlabel[Theorem 1.]The proof starts from the normalized row expressions of Table 3. It checks the score separation over real weights, the specified absolute tolerances, the two-variable denominator minimization and an explicit family with identical summaries. Separate lemmas check numerical side conditions and the linear-order upper bound. The translation to a binary-encoded input matrix, the complexity classifications and the algorithms of Sections 7–10 remain arguments in the text.

#emphlabel[Explicit weights.]Lean checks the gain identity and prefix rule of Section 11 under the stated optimality assumptions, the cutoff and scalar counterexample of Appendix B, and the recovery argument of Appendix C. Theorems 4 and 5 are supported by the primal–dual identity, a worst-case label calculation and the soundness of rational decision functions over real refits. These functions can reject inconclusive witnesses. The joint test in Section 13 also permits independent per-column activation errors.

#emphlabel[Reoptimization.]Theorem 6 uses the linear tests and an attaining point as hypotheses. The formal development links the response vectors to the ridge gains under the normal equations and optimality conditions. The two-row result in Section 15 is checked directly, without assumptions about a numerical optimizer.

#emphlabel[Software boundary.]The Lean parser, external solver, Python implementation, timing measurements and standardization pipeline have no end-to-end verification. A machine check of a decoded certificate concerns the exact rational inputs it contains. The user of a certificate must also verify that it represents the intended data and uncertainty set.

== Data and reproducibility
#note[Tables 5–8 use four datasets from the UCI Machine Learning Repository under #link("https://creativecommons.org/licenses/by/4.0/")[CC BY 4.0]. We standardized features and targets using training statistics. The data sources are #link("https://doi.org/10.24432/C5PK67")[Yeh, Concrete Compressive Strength (1998)], #link("https://doi.org/10.24432/C56S3T")[Cortez et al., Wine Quality (2009), white wine only], #link("https://doi.org/10.24432/C5002N")[Tfekci and Kaya, Combined Cycle Power Plant (2014), first sheet], and #link("https://doi.org/10.24432/C5W894")[Fanaee-T, Bike Sharing (2013), hourly observations]. For Bike Sharing we removed the row identifier, date, and both component counts. The archive includes timings, chosen indices, audit summaries, scripts and synthetic certificates. Table 6 uses seeds 60–63. Real-data packets can be generated locally from the cited archives.]

== Contributions and disclosure
#note[An internal research discussion suggested the weights $(3,1,1,1)$ and auxiliary constraints in the positive-residual construction. The present argument combines them with free outputs, perturbation estimates, and a finite certificate for exact comparisons. GPU studies motivated Appendices A–C. Generative AI assisted with derivations, searches, drafting, experiments and Lean proofs. The new certificates apply established duality and fractional programming to a finite refit comparison. We make no priority claim for those general techniques. The manuscript has not undergone external peer review.]

#note[*Dataset publication credits.* Concrete data © Prof. I-Cheng Yeh. See Yeh, _Cement and Concrete Research_ 28, 1797–1808 (1998), Cortez et al., _Decision Support Systems_ 47, 547–553 (2009), Tüfekci, _International Journal of Electrical Power & Energy Systems_ 60, 126–140 (2014), Kaya, Tüfekci and Gürgen, ICETCEE, 13–18 (2012), and Fanaee-T and Gama, _Event labeling combining ensemble detectors and background knowledge_, #box[doi:10.1007/s13748-013-0040-3].]

#note[*License.* The original text, figures and tables of this paper are licensed under #link("https://creativecommons.org/licenses/by/4.0/")[Creative Commons Attribution 4.0 International]. Credit this title and version, link the ridge-gains project and license, and indicate changes. Third-party material retains its own terms.]

#pagebreak()

= Appendix A. When fewer products take longer

The prefix rule can spare most of the work in one matrix product. Does it save time once the cost of finding and gathering the survivors is included? A first GPU run suggested a reversal of the CPU result in Section 11. That comparison also changed the factorization policy. We therefore tested both policies on both devices using the same PyTorch code.

== A.1. Keeping the selection problem fixed

We reused the 16 pairs in Table 5, including their splits, initial features and eight candidate pools. The full method scores all 256 candidates. Prefix reuse scores four pilots, then completes the surviving columns. Top eight ranks all candidates with the old coefficients frozen and evaluates refitted gains only for its shortlist. All three methods update the model after each choice.

Rebuilding computes a fresh Cholesky factor for the initial fit and for each of eight refits. Prefix reuse also factors the prefix design eight times. Incremental fitting extends the full factor eight times and updates the coefficients. Prefix reuse extends its own factor seven times. The pilot used rebuilding alone. Its timings are shown separately. The four further runs form a matched comparison across devices and policies.

#cap(7)[Median eight-step times in milliseconds. Each ratio is the median of 16 within-pair ratios to full scoring, computed before rounding. Each count gives the pairs in which the method was faster than full scoring.]
#block[
#set text(size:9.7pt)
#set par(leading:.45em,justify:false)
#table(columns:(auto,auto,1fr,1fr,1fr,.75fr,1fr,1fr,.75fr),
 stroke:(x,y)=>(bottom:.45pt+rgb("#becfd1")),fill:(x,y)=>if y==0 {tint},
 inset:(x:3.5pt,y:5pt),align:(left,left,right,right,right,right,right,right,right),
 [*Device*],[*Factors*],[*Full*],[*Prefix*],[*Ratio*],[*Wins*],[*Top 8*],[*Ratio*],[*Wins*],
 [GPU pilot],[rebuild],[38.24],[44.39],[1.185],[0],[25.34],[0.666],[12],
 [CPU],[rebuild],[206.06],[158.12],[0.763],[15],[120.71],[0.560],[16],
 [CPU],[incremental],[165.62],[102.90],[0.656],[16],[71.14],[0.401],[16],
 [GPU],[rebuild],[37.61],[43.21],[1.156],[0],[24.68],[0.658],[12],
 [GPU],[incremental],[23.55],[34.79],[1.524],[0],[17.56],[0.749],[12],
)
]
#note[We used binary64, one CPU thread (Core i9-13900HX) and a GeForce RTX 4060 Laptop GPU. After one warm-up per method we took four timings in shuffled order and used each method's median. Wall time includes the initial fit, activation, selection, copies and refitting, with CUDA synchronization at both ends. Data loading, pool generation, initial features, transfers to the device and held-out evaluation are excluded. Table 5 uses a separate NumPy/SciPy implementation and a different comparator.]

== A.2. What the timing can tell us

Prefix reuse matched all 128 full choices. It processed at most 98 survivors per step, so it never fell back to a dense pass. Summing $m s+l(N-s)$ from Section 11 over all steps gives 26,897,492 candidate–row pairs, or 25.4% of the full total. This count excludes activation, solves, copies and the old design width $p$.

Prefix reuse was slower in every GPU pair under both policies. Rebuilding alone cannot explain the reversal. The GPU implementation synchronizes to collect survivors and gathers rows for smaller matrix products. We timed these operations together with the rest of the algorithm. Their individual effects and the sizes at which the comparison changes remain open.

Top eight matched 56 of 128 indices along its own path. Once choices diverge, the models differ. When we ranked candidates at each full-scoring state, the winner appeared in the frozen top eight only 69 times and ranked as low as 68th. After eight steps the shortcut gave lower test error in five pairs, higher in nine and equal within $10^(-12)$ in two. These are fixed-step results. Table 5 addresses equal time on the CPU. A separate QR replay matched the choices on both paths.

#statement[Agreement alone cannot certify a winner. In a separate test we used 255 copies of $(1,0)$ and put $(1,2^(-55))$ in position two (Section 15). Full and prefix scoring both returned the first index on both devices. The exact winner is the second.]

#pagebreak()

= Appendix B. Which shortlists can we trust?

A GPU can score a fixed number of columns without waiting to learn how many passed a test. This suggests keeping the $k$ largest prefix bounds at each step. A shortlist might contain the winner even when its scores give us no way to rule out all remaining candidates. We first quantify this distinction, then measure the cost of resolving it.

== B.1. A strict test and the width it needs

Write $g_i$ for the full gain and $u_i >= g_i$ for its upper bound, such as the one in Section 11. In a pool of $m$ candidates take any set $K$ of the $k$ largest bounds, $1 <= k < m$. Break ties in *gains* by the lowest original index. Let $L=max_(i in K) g_i$, $B=max_(i in.not K) u_i$ and $G=max_i g_i$. Choose any function $a$ with $a(x) <= x$. A downward adjustment makes exclusion more conservative.

#statement[#emphlabel[Proposition B.1.]Accept the shortlist if and only if $B < a(L)$. In exact arithmetic, acceptance preserves the winner, including the tie rule. The test passes exactly when
$ k >= h, quad h = abs({i : u_i >= a(G)}). $
Here $h$ measures the width required by this particular test. The winner's own rank by upper bound may be much smaller.]

If the test passes, every omitted gain is below $L$. Thus $L=G$, and all $h$ candidates are inside. Conversely, if $k >= h$, every candidate whose bound reaches $a(G)$ lies inside, including every maximizer. Hence $L=G$ and $B<a(G)$. This argument also covers a tie at the cutoff, since *all* bounds equal to the threshold count toward $h$. #qed

Use the same initial state, pools and deterministic update from the selected index. A passing step then leaves the next state identical to full selection. Induction gives a way to audit an entire speculative path. Its tests all pass exactly when the fixed width reaches the largest $h$ along the full path. A first failure suffices to reject the attempt. Later states of that attempt may differ. This use of upper bounds follows the usual threshold stopping principle #refs[19]. The width formula is elementary and does not give a lower bound for other tests.

== B.2. The winner can come last

Use eight labels equal to 9, a penalized intercept and $lambda=1$. The old coefficient is 8 and all residuals are 1. Let the scalar input be zero once and one seven times. Retain just the first row in the denominator. A ReLU taking values $(x,y)$ on these two inputs has bound
$ u(x,y)=(x+7y)^2 / (1+x^2/2), $
since the auxiliary fit minimizes $1+c^2+(x-c)^2$ at $c=x/2$.

Take the feature $op("ReLU")(1+X/4)$ and any number of distinct rivals $op("ReLU")(t X)$ with $t>=2$. The first bound is $507/8$, whereas every rival has bound at least 196. Yet setting both output coefficients to 4 for the first feature gives loss $1+4^2+4^2=33$. For every rival, the first row and the intercept penalty alone cost $(9-w)^2+w^2>=81/2$ at any intercept $w$. Any list of fewer than all candidates taken in descending bound order therefore misses the unique winner. The strict test rejects the list. This example uses unrestricted ReLU weights. It concerns the rule in Section 11, independent of the random sampling scheme used for timing.

#pagebreak()

= Appendix B continued. A GPU diagnostic

== B.3. Would free access to the survivor list suffice?

We repeated the 16 pairs from Appendix A on the same GPU in binary64. Dynamic screening uses four pilots and collects the remaining indices on the device. Replay supplies those indices from a previous run, still computes every mask and checks the masks after timing. Its list is unavailable on a new input. A second replay forces a device synchronization at each of the eight collection points.

The fixed-width methods select the $k$ largest bounds and read the next bound as $B$. They check all eight margins together after the path, using $a(L)=L-10^(-9)(1+abs(L))$. If any test fails, they discard the path and run full scoring from the initial state. This adjustment is heuristic in binary64. Neither the test nor a floating-point restart supplies the certificate of Section 12.

#cap(8)[Six timed repeats per pair after warm-up. Each block gives median milliseconds, median paired ratio to full scoring, faster pairs and paths requiring a full restart (out of 16). Full scoring is the reference. The two replays are diagnostics.]
#block[
#set text(size:9.6pt)
#set par(leading:.43em,justify:false)
#table(columns:(auto,1fr,1fr,.7fr,.85fr,1fr,1fr,.7fr,.85fr),
 stroke:(x,y)=>(bottom:.45pt+rgb("#becfd1")),fill:(x,y)=>if y<=1 {tint},
 inset:(x:3.1pt,y:4.3pt),align:(left,right,right,right,right,right,right,right,right),
 [],table.cell(colspan:4,align:center)[*Rebuilt factors*],table.cell(colspan:4,align:center)[*Incremental factors*],
 [*Method*],[*ms*],[*Ratio*],[*Wins*],[*Retries*],[*ms*],[*Ratio*],[*Wins*],[*Retries*],
 [Full],[38.982],[1.000],[0],[0],[23.840],[1.000],[0],[0],
 [Dynamic],[43.844],[1.147],[0],[0],[32.550],[1.384],[0],[0],
 [Replay + sync],[42.649],[1.111],[0],[0],[31.666],[1.361],[0],[0],
 [Replay],[41.396],[1.067],[0],[0],[30.004],[1.257],[0],[0],
 [Width 32],[75.274],[1.944],[3],[9],[47.586],[2.002],[0],[9],
 [Width 64],[38.546],[1.504],[6],[6],[26.389],[1.893],[1],[6],
 [Width 128],[41.280],[1.063],[0],[0],[25.082],[1.053],[4],[0],
)
]
#note[The outer clock includes factor and denominator checks, index transfer, the margin decision and any restart. It excludes input staging, list recording, mask comparisons and test error. Table 7 used an inner clock. The method order was shuffled. These experiments reuse splits and do not add independent datasets.]

Replay lost every pair. Adding synchronization increased median paired time by 1.160 and 2.184 ms for rebuilt and incremental factors, respectively. This difference includes scheduling effects and cannot isolate the cost of #raw("torch.nonzero"). Width 64 with rebuilding illustrates a reversal. Its median time was lower than full scoring's, yet it won only six pairs. The paired ratios account for the different costs of the datasets.

== B.4. A correct guess can still trigger a restart

In an independent QR calculation, the full winner was among the eight largest *prefix bounds* at all 128 states. The frozen ranking put it in the first eight only 69 times. Width eight failed the exclusion test at 117 states. At step seven on white wine, seed 62, the winner ranked second but the test required 98 slots. A separate GPU run logged all 768 tentative choices across three widths and two policies. Each matched full scoring even before restart. Every restart agreed with the QR test.

On four further seeds per dataset (70–73), the largest winner rank was four and the largest required width was 92. Width eight failed at 120 of 128 states. These untimed splits reuse the same sources. They give no guarantee for other pools, as Section B.2 shows.

#pagebreak()
= Appendix C. Recovering from a failed test

A failed test need not force a complete restart. Suppose the first six steps pass and the seventh fails. We can restore the fit after step six and score all columns at steps seven and eight. We can sometimes do even less. If a full comparison confirms the seventh choice, the state used at step eight is still valid.

== C.1. Which decisions can be kept?

Include the step number and all data needed to continue in the state $s$. At that state let $p(s)$ and $f(s)$ be the tentative and full winning indices, with the same tie rule. Both runs update by $A(s,j)$ after selecting index $j$. Let $T(s)$ be any test whose success implies $p(s)=f(s)$. For example, Proposition B.1 supplies such a test under its exact bounds.

#statement[#emphlabel[Proposition C.1.]Run $n$ tentative steps. Let $d$ count consecutive passes from the start, up to $n$. The same test on the full trajectory gives the same $d$. Retain the first $d$ choices and restore their final state. Full selection for the remaining $n-d$ steps reproduces every index and post-update state of the full run. The conclusion also holds if a failed test is accepted after checking $p(s)=f(s)$ by full scoring at its saved state.]

Both runs start in the same state. At each passing step they choose the same index and apply the same update, so they reach the same next state. They therefore encounter the same first rejection, if any. Induction from the common checkpoint now gives the full suffix. For the last assertion replace $T$ by $T or (p=f)$. Even if we check several rejected steps in advance, no decision after the first disagreement is used. #qed

== C.2. Why a single edit can be wrong

Take the eight rows and penalized intercept of Section B.2. Represent each column by its first and repeated values. Use width one and indices starting at zero. The three pools, each padded to eight with zeros, are
$ {(1/4,1/4)}, quad {(1,5/4),(0,2),dots,(0,8)}, quad {(1,2),(2,1)}. $
The tentative choices are $(0,7,1)$. The first test passes and the second fails. Full selection gives $(0,0,0)$. Even a full third comparison after the wrong second choice prefers index one. Editing only the second index therefore leaves a wrong third choice. After the correct second choice, the third-step full gains are 11.125 and 8.910, rounded to three decimals. After the incorrect choice they are 13.118 and 25.900.

To reproduce this calculation let $(a_i,b_i)$ be the two row values of each existing column, including the intercept. On vectors with this row pattern, $I+H H^tr$ acts by the matrix
$ mat(1+sum a_i^2, 7sum a_i b_i; sum a_i b_i, 1+7sum b_i^2). $
Solve with right-hand sides $(9,9)$ and the candidate. Use weights one and seven in the inner products for the gain. Lean and a separate Python calculation check the resulting rational comparisons.

Value speculation already uses validation and re-execution #refs[20]. Blockwise decoding also keeps a verified greedy prefix #refs[21]. Our question is how much a ridge implementation gains by retaining the fit and checking only uncertain selections.

#refentry(20,"https://liberty.princeton.edu/Publications/pldi10_specpl.pdf")[P. Prabhu, G. Ramalingam and K. Vaswani. Safe programmable speculative parallelism. _PLDI_, 2010, p. 2 of the linked manuscript.]
#refentry(21,"https://arxiv.org/abs/1811.03115")[M. Stern, N. Shazeer and J. Uszkoreit. Blockwise parallel decoding for deep autoregressive models. _NeurIPS_, 2018, §3.]

#pagebreak()
= Appendix C continued. Charging for recovery

== C.3. Three ways to recover

*Suffix* saves the design, factor, coefficients and residual before each choice. It checks all margins at the end and rolls back to the first rejection. Out-of-place updates let us keep references to existing tensors. *Recheck* also scores every rejected pool in full at its saved state. It rolls back only to the first changed index. *Online* checks each margin immediately and switches to full scoring from the first rejection. It reuses that step's activations and needs no saved path.

#cap(9)[Paired time ratios for 16 splits per row. $W$ denotes the original method with a whole restart on failure, $F$ direct full scoring. The first three counts give restarted paths, steps retained on those paths by Suffix, and pools rescored by Recheck. Each method reports its time relative to $W$ and $F$, then wins against each. Smaller ratios are better.]
#block[
#set text(size:8.7pt)
#set par(leading:.40em,justify:false)
#table(columns:(auto,auto,auto,auto,auto,1fr,1fr,1fr,auto,1fr,1fr,auto,1fr,1fr,auto),
 stroke:(x,y)=>(bottom:.40pt+rgb("#becfd1")),fill:(x,y)=>if y<=1 {tint},
 inset:(x:2.25pt,y:3.9pt),align:(x,y)=>if x==0 {left} else {right},
 table.cell(colspan:6,align:center)[*Reference and counts*],
 table.cell(colspan:3,align:center)[*Suffix*],table.cell(colspan:3,align:center)[*Recheck*],table.cell(colspan:3,align:center)[*Online*],
 [*Factor*],[$k$],[*Run*],[*Keep*],[*Test*],[$W\/F$],[/$W$],[/$F$],[*Wins*],[/$W$],[/$F$],[*Wins*],[/$W$],[/$F$],[*Wins*],
 [rebuild],[32],[9],[13],[47],[1.953],[0.977],[1.651],[15/3],[0.749],[1.376],[13/3],[0.544],[1.055],[12/3],
 [rebuild],[64],[6],[8],[16],[1.600],[0.980],[1.521],[13/6],[0.964],[1.097],[11/6],[1.021],[1.057],[7/2],
 [rebuild],[96],[1],[6],[1],[1.015],[0.997],[1.011],[13/3],[0.996],[1.011],[12/4],[1.032],[1.050],[2/0],
 [rebuild],[128],[0],[0],[0],[1.059],[0.996],[1.053],[12/0],[0.996],[1.055],[12/0],[1.032],[1.095],[1/0],
 [incremental],[32],[9],[13],[47],[2.036],[0.943],[1.859],[13/0],[0.909],[1.722],[14/0],[0.580],[1.185],[11/0],
 [incremental],[64],[6],[8],[16],[1.894],[0.958],[1.748],[12/0],[0.979],[1.385],[11/0],[1.072],[1.262],[6/0],
 [incremental],[96],[1],[6],[1],[1.213],[1.003],[1.215],[8/0],[0.969],[1.162],[11/0],[1.108],[1.356],[1/0],
 [incremental],[128],[0],[0],[0],[1.126],[0.988],[1.117],[9/1],[1.030],[1.157],[5/0],[1.231],[1.415],[0/0],
)
]
#note[Same GPU and splits as Table 8. Within each split, width and factor policy we took the median of eight timings per method, then formed ratios before taking medians across splits. Four shuffled orders alternated with their reversals after warm-up. Synchronized elapsed time includes the initial fit, state retention, checks, copies, recovery, recomputation and index transfer. Input staging, held-out prediction and comparison with the reference are excluded.]

== C.4. A faster recovery can still lose to full scoring

At width 64, six paths restarted. Three failed on the first step. Over all six restarts, Online took 0.532 and 0.515 times the whole-restart time with rebuilt and incremental factors, respectively. Its ratios to direct full scoring were 1.059 and 1.132. On the ten paths without rejection its ratios to the whole method were 1.040 and 1.129. Suffix also used more memory. Peak extra tensor storage during warm-up rose from 30.1 to 62.5 MiB.

A separate control kept the same checkpoints but restarted at the initial fit on any rejection. For the three width-64 splits first rejected after step one, Suffix took 0.826 and 0.845 times that control's time. For first-step failures the two did the same work (1.002 and 0.975). The seventh-step failure on white wine at width 96 gave ratios of 0.652 and 0.666. We selected this late case after inspecting its cutoff.

All timed choices matched full scoring. The tentative paths at these widths already had the right indices. An untimed GPU stress test at widths one and four produced disagreements on 14 and four paths respectively under each policy. All three recovery methods restored all eight choices in every case. We retain the numerical limitation of Section 15. Neither a positive floating-point margin nor a full restart certifies the exact answer.
