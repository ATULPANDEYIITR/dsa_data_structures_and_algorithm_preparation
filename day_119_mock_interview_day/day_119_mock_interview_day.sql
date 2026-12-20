-- Day 119: mock interview sessions, attempts, scorecards, and review summaries.
CREATE TABLE IF NOT EXISTS mock_interview_sessions(
    session_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    session_label TEXT NOT NULL,
    session_date DATE NOT NULL DEFAULT CURRENT_DATE,
    planned_minutes INTEGER NOT NULL DEFAULT 140 CHECK(planned_minutes>0),
    notes TEXT,
    UNIQUE(session_label,session_date)
);
CREATE TABLE IF NOT EXISTS mock_interview_attempts(
    attempt_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    session_id BIGINT NOT NULL REFERENCES mock_interview_sessions(session_id) ON DELETE CASCADE,
    question_title TEXT NOT NULL,
    topic TEXT NOT NULL,
    difficulty TEXT NOT NULL CHECK(difficulty IN('Easy','Medium','Hard')),
    planned_minutes INTEGER NOT NULL CHECK(planned_minutes>0),
    elapsed_minutes INTEGER NOT NULL CHECK(elapsed_minutes>0),
    understanding SMALLINT NOT NULL CHECK(understanding BETWEEN 0 AND 4),
    approach SMALLINT NOT NULL CHECK(approach BETWEEN 0 AND 4),
    correctness SMALLINT NOT NULL CHECK(correctness BETWEEN 0 AND 4),
    complexity SMALLINT NOT NULL CHECK(complexity BETWEEN 0 AND 4),
    edge_cases SMALLINT NOT NULL CHECK(edge_cases BETWEEN 0 AND 4),
    communication SMALLINT NOT NULL CHECK(communication BETWEEN 0 AND 4),
    reflection TEXT NOT NULL
);
CREATE OR REPLACE VIEW mock_interview_attempt_report AS
SELECT attempt_id,session_id,question_title,topic,difficulty,planned_minutes,elapsed_minutes,
       understanding+approach+correctness+complexity+edge_cases+communication AS score_out_of_24,
       (understanding+approach+correctness+complexity+edge_cases+communication)>=18 AS practice_target_met,
       reflection
FROM mock_interview_attempts;
CREATE OR REPLACE VIEW mock_interview_session_report AS
SELECT s.session_id,s.session_label,count(a.attempt_id) AS attempts,
       coalesce(sum(a.elapsed_minutes),0) AS elapsed_minutes,
       round(avg(a.understanding+a.approach+a.correctness+a.complexity+a.edge_cases+a.communication),2) AS average_score
FROM mock_interview_sessions s LEFT JOIN mock_interview_attempts a USING(session_id)
GROUP BY s.session_id,s.session_label;

INSERT INTO mock_interview_sessions(session_label,planned_minutes,notes)
VALUES('Practice Round 1',140,'30 + 35 + 45 minutes for problems; 30 minutes review.')
ON CONFLICT(session_label,session_date) DO NOTHING;
INSERT INTO mock_interview_attempts(session_id,question_title,topic,difficulty,planned_minutes,elapsed_minutes,
    understanding,approach,correctness,complexity,edge_cases,communication,reflection)
SELECT session_id,'Two Sum','Arrays','Easy',30,24,4,4,4,4,3,4,'Explain lookup before insertion.'
FROM mock_interview_sessions s
WHERE s.session_label='Practice Round 1'
AND NOT EXISTS(SELECT 1 FROM mock_interview_attempts a WHERE a.session_id=s.session_id AND a.question_title='Two Sum');
SELECT * FROM mock_interview_session_report;
