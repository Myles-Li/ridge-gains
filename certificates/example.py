"""Run the close comparison or emit a packet for the Lean checker."""
from checker import Problem, Proof, Q
from propose import select
from packet import packet


def close():
    P = Problem([[1],[1]], [2,1], [[1,0],[1,Q(1,2**55)]])
    # Same witnesses as Ridge/Examples.lean. Both challenger slots have length two.
    B = ((Q(3,5),Q(1,5)),)*2
    return P, Proof(1,(Q(4,5),),Q(3,5),B)


if __name__ == "__main__":
    import sys
    P,W = close()
    if "--packet" in sys.argv:
        print(packet(P,W,Q(1,2**32)))
    else:
        print("Accepted at label radius 2^-32:",P.accepts(W,Q(1,2**32)))
        print("Accepted at label radius 2^-24:",P.accepts(W,Q(1,2**24)))
        print("Scaled lower margin at radius zero:",P.margins(W)[0])
        proposal,counts = select(P)
        print("Certified index (zero based):",proposal.j)
        print("Exact refits:",counts["exact_refits"])
