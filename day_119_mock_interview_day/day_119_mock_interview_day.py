#!/usr/bin/env python3
"""Day 119: plan timed mock interviews, record results and identify weak areas."""
from dataclasses import dataclass, field
from statistics import mean

SESSION_PLAN = [
    ("Problem 1",30),("Problem 2",35),("Problem 3",45),("Review",30)
]
DIMENSIONS=("understanding","approach","correctness","complexity","edge_cases","communication")

@dataclass
class Attempt:
    title: str
    topic: str
    difficulty: str
    minutes: int
    scores: dict
    reflection: str

@dataclass
class MockInterview:
    date_label: str
    attempts: list = field(default_factory=list)

    def add(self, attempt: Attempt):
        if attempt.minutes<=0:raise ValueError("elapsed minutes must be positive")
        if attempt.difficulty not in {"Easy","Medium","Hard"}:raise ValueError("invalid difficulty")
        if set(attempt.scores)!=set(DIMENSIONS):raise ValueError("six rubric scores required")
        if any(not isinstance(v,int) or not 0<=v<=4 for v in attempt.scores.values()):
            raise ValueError("rubric scores must be integers from 0 to 4")
        self.attempts.append(attempt)

    def summary(self):
        if not self.attempts:return {"attempts":0,"average_score":0,"minutes":0}
        totals=[sum(a.scores.values()) for a in self.attempts]
        return {"attempts":len(self.attempts),"average_score":round(mean(totals),2),
                "minutes":sum(a.minutes for a in self.attempts),
                "target_met":all(score>=18 for score in totals)}

    def weakest_dimension(self):
        if not self.attempts:return None
        averages={d:mean(a.scores[d] for a in self.attempts) for d in DIMENSIONS}
        return min(averages,key=averages.get),round(min(averages.values()),2)

def main():
    interview=MockInterview("Practice Round 1")
    examples=[
        Attempt("Two Sum","Arrays","Easy",24,dict(zip(DIMENSIONS,[4,4,4,4,3,4])),"Explain why lookup happens before insertion."),
        Attempt("Course Schedule","Graphs","Medium",38,dict(zip(DIMENSIONS,[4,3,3,3,2,3])),"Practice cycle detection explanation."),
        Attempt("Coin Change","Dynamic Programming","Medium",43,dict(zip(DIMENSIONS,[3,3,3,2,2,3])),"State and transition needed more precision.")
    ]
    for attempt in examples:interview.add(attempt)
    print("Suggested timed plan:",SESSION_PLAN)
    print("Session summary:",interview.summary())
    print("Weakest dimension:",interview.weakest_dimension())
    assert interview.summary()["attempts"]==3 and interview.summary()["minutes"]==105
    assert interview.weakest_dimension()[0]=="edge_cases"
    print("All Day 119 checks passed.")

if __name__=="__main__":main()
