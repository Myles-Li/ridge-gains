"""Reusable exact tables for a single penalized constant column.
Prefix sum and prefix squared norm are supplied by caller.
"""
from fractions import Fraction as F
from collections import Counter
from sharp import point,root_sign,peak,cmp

class Intercept:
    def __init__(self,b):
        b=list(map(F,b))
        if not b: raise ValueError('tail must be nonempty')
        self.q=len(b)
        self.data=[self.build(b),self.build([-v for v in b])]

    @staticmethod
    def build(b):
        # Entries at a knot use active set immediately on its left.
        A=F(sum(v>=0 for v in b))
        J=sum((v for v in b if v>0),F(0))
        B=sum((v*v for v in b if v>0),F(0))
        knots=[]
        counts=Counter(b)
        first=A,J,B
        for t in sorted(1/v for v in counts if v):
            v=1/t
            k=counts[v]
            W=A-2*t*J+t*t*B
            knots.append((t,W,t*B-J,A,J,B))
            mult=k if v<0 else -k
            A+=mult
            J+=mult*v
            B+=mult*v*v
        return first,knots,(A,J,B),peak(b,F(1))

    def support(self,c,R):
        c,R=F(c),F(R)
        if not R and not c: return point(0)
        if R<=0: raise ValueError
        for j in (0,1):
            u,v,w=self.data[j][-1]
            if cmp((u,v,R*w),point(c if j==0 else -c))<0: raise ValueError('inconsistent summary')
        first,knots,last,_=self.data[int(c<0)]
        c=abs(c)
        A,J,B=first
        if c and c*c==R*B: return point(c*J/B)
        if c==0 and not B: return F(0),F(1),R*A
        lo,hi=0,len(knots)
        while lo<hi:
            mid=(lo+hi)//2
            t,W,u,*_=knots[mid]
            if not W or root_sign(u,c,W/R)>=0: hi=mid
            else: lo=mid+1
        if lo<len(knots):
            t,W,u,A,J,B=knots[lo]
            if W==0: return point(t*c)
            if root_sign(u,c,W/R)==0: return t*c,F(1),R*W
        else: A,J,B=last
        return c*J/B,F(1),(R-c*c/B)*(A-J*J/B)

    def min_den(self,prefix_n,prefix_sum,prefix_R,c,R,lam):
        if lam<=0 or prefix_n<0 or prefix_sum<0 or prefix_R<0: raise ValueError
        u,v,w=self.support(c,R)
        u+=F(prefix_sum)
        A=F(lam)+prefix_n+self.q
        return F(lam)+F(prefix_R)+F(R)-(u*u+v*v*w)/A,-2*u*v/A,w

if __name__=='__main__':
    from itertools import product
    from sharp import support,min_den
    import random
    total=ok=0
    def test(b,examples):
        global total,ok
        table=Intercept(b)
        for c,R in examples:
            total+=1
            try: result=support([1]*len(b),b,c,R)[0]
            except ValueError:
                try: table.support(c,R)
                except ValueError: continue
                raise AssertionError((b,c,R))
            assert cmp(table.support(c,R),result)==0,(b,c,R)
            ok+=1
    for b in product(range(-2,3),repeat=3):
        test(b,product(range(-4,5),[0,1,2,4]))
    rng=random.Random(41029)
    for _ in range(150):
        b=[rng.randint(-8,8) for i in range(20)]
        ex=[]
        for j in range(6):
            x=[rng.randint(0,4) for _ in b]
            c=sum(t*v for t,v in zip(b,x))
            R=sum(v*v for v in x)
            ex.append((c,R))
        test(b,ex)
        d=Intercept(b).min_den(2,3,5,c,R,1)
        assert cmp(d,min_den([1,1],[1,2],[1]*len(b),b,c,R,1))==0
    print('table checks',total,'feasible',ok,'denominator checks 150')
