#!/usr/bin/env python3
"""Day 120: competitive programming toolkit and correctness-first contest harness."""
import sys
from typing import List

def fast_ints():
    """Read whitespace-separated integers efficiently from standard input."""
    for token in sys.stdin.buffer.read().split():
        yield int(token)

def gcd(a:int,b:int)->int:
    """Iterative Euclidean algorithm; result is non-negative."""
    a,b=abs(a),abs(b)
    while b:a,b=b,a%b
    return a

def mod_pow(base:int,exponent:int,modulus:int)->int:
    """Binary exponentiation. Requires exponent >= 0 and modulus > 0."""
    if exponent<0 or modulus<=0:raise ValueError("exponent must be non-negative and modulus positive")
    result=1%modulus;base%=modulus
    while exponent:
        if exponent&1:result=(result*base)%modulus
        base=(base*base)%modulus;exponent>>=1
    return result

def sieve(limit:int)->List[int]:
    """Return all primes <= limit using the Sieve of Eratosthenes."""
    if limit<0:raise ValueError("limit must be non-negative")
    prime=bytearray([1])*(limit+1)
    prime[0]=0
    if limit>=1:prime[1]=0
    p=2
    while p*p<=limit:
        if prime[p]:
            for multiple in range(p*p,limit+1,p):prime[multiple]=0
        p+=1
    return [i for i,is_prime in enumerate(prime) if is_prime]

class DSU:
    def __init__(self,n):
        if n<0:raise ValueError("n must be non-negative")
        self.parent=list(range(n));self.size=[1]*n
    def find(self,x):
        if not 0<=x<len(self.parent):raise IndexError("vertex out of range")
        while x!=self.parent[x]:
            self.parent[x]=self.parent[self.parent[x]];x=self.parent[x]
        return x
    def union(self,a,b):
        a=self.find(a);b=self.find(b)
        if a==b:return False
        if self.size[a]<self.size[b]:a,b=b,a
        self.parent[b]=a;self.size[a]+=self.size[b];return True
    def connected(self,a,b):return self.find(a)==self.find(b)

def main():
    assert gcd(-48,18)==6 and gcd(0,0)==0
    assert mod_pow(2,10,1000)==24 and mod_pow(7,0,13)==1
    assert sieve(20)==[2,3,5,7,11,13,17,19] and sieve(1)==[]
    d=DSU(4);d.union(0,1);d.union(2,3)
    assert d.connected(0,1) and not d.connected(0,2)
    print("gcd(48,18):",gcd(48,18))
    print("2^10 mod 1000:",mod_pow(2,10,1000))
    print("Primes <= 30:",sieve(30))
    print("All Day 120 checks passed.")

if __name__=="__main__":main()
