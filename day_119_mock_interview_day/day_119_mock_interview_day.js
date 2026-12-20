"use strict";
// Day 119: mock interview score and reflection tracker.
const PLAN=[["Problem 1",30],["Problem 2",35],["Problem 3",45],["Review",30]];
const DIMENSIONS=["understanding","approach","correctness","complexity","edge_cases","communication"];
class MockInterview{
    constructor(label){this.label=label;this.attempts=[];}
    add(a){
        if(!a.title||!a.topic||!Number.isInteger(a.minutes)||a.minutes<=0)throw new Error("invalid attempt metadata");
        if(!["Easy","Medium","Hard"].includes(a.difficulty))throw new Error("invalid difficulty");
        if(DIMENSIONS.some(k=>!Number.isInteger(a.scores[k])||a.scores[k]<0||a.scores[k]>4))throw new Error("six scores from 0 to 4 required");
        this.attempts.push(a);
    }
    summary(){
        const totals=this.attempts.map(a=>DIMENSIONS.reduce((s,k)=>s+a.scores[k],0));
        return {attempts:totals.length,averageScore:totals.length?totals.reduce((a,b)=>a+b,0)/totals.length:0,
                minutes:this.attempts.reduce((s,a)=>s+a.minutes,0),targetMet:totals.length>0&&totals.every(x=>x>=18)};
    }
    weakestDimension(){
        if(!this.attempts.length)return null;
        const averages=DIMENSIONS.map(k=>[k,this.attempts.reduce((s,a)=>s+a.scores[k],0)/this.attempts.length]);
        averages.sort((a,b)=>a[1]-b[1]);return averages[0];
    }
}
const score=(u,a,c,x,e,m)=>({understanding:u,approach:a,correctness:c,complexity:x,edge_cases:e,communication:m});
const interview=new MockInterview("Practice Round 1");
interview.add({title:"Two Sum",topic:"Arrays",difficulty:"Easy",minutes:24,scores:score(4,4,4,4,3,4),reflection:"Explain lookup before insertion."});
interview.add({title:"Course Schedule",topic:"Graphs",difficulty:"Medium",minutes:38,scores:score(4,3,3,3,2,3),reflection:"Practice cycle detection."});
interview.add({title:"Coin Change",topic:"Dynamic Programming",difficulty:"Medium",minutes:43,scores:score(3,3,3,2,2,3),reflection:"State and transition need precision."});
console.log("Timed plan:",PLAN,"Summary:",interview.summary(),"Weakest:",interview.weakestDimension());
console.assert(interview.summary().attempts===3&&interview.summary().minutes===105&&interview.weakestDimension()[0]==="edge_cases");
console.log("All Day 119 checks passed.");
