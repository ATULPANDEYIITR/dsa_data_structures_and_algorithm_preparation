-- Day 120: contest tracking and performance-review schema in PostgreSQL.
CREATE TABLE IF NOT EXISTS dsa_contests(
    contest_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    contest_name TEXT NOT NULL,
    platform TEXT NOT NULL,
    started_at TIMESTAMPTZ NOT NULL,
    duration_minutes INTEGER NOT NULL CHECK(duration_minutes>0)
);
CREATE TABLE IF NOT EXISTS dsa_contest_problems(
    problem_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    contest_id BIGINT NOT NULL REFERENCES dsa_contests(contest_id) ON DELETE CASCADE,
    problem_code TEXT NOT NULL,
    title TEXT NOT NULL,
    points INTEGER NOT NULL CHECK(points>0),
    UNIQUE(contest_id,problem_code)
);
CREATE TABLE IF NOT EXISTS dsa_contest_submissions(
    submission_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    contest_id BIGINT NOT NULL REFERENCES dsa_contests(contest_id) ON DELETE CASCADE,
    problem_id BIGINT NOT NULL REFERENCES dsa_contest_problems(problem_id),
    participant TEXT NOT NULL,
    verdict TEXT NOT NULL CHECK(verdict IN('Accepted','Wrong Answer','Time Limit','Runtime Error','Compilation Error')),
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    execution_ms INTEGER CHECK(execution_ms IS NULL OR execution_ms>=0),
    memory_kb INTEGER CHECK(memory_kb IS NULL OR memory_kb>=0)
);
CREATE INDEX IF NOT EXISTS idx_contest_submissions_leaderboard
    ON dsa_contest_submissions(contest_id,participant,verdict);
CREATE INDEX IF NOT EXISTS idx_contest_submissions_problem
    ON dsa_contest_submissions(problem_id,submitted_at);

-- Deduplicate accepted attempts per problem before summing scores so retries do not
-- add the same problem's points to a participant's total more than once.
CREATE OR REPLACE VIEW dsa_contest_leaderboard AS
WITH participant_rows AS (
    SELECT DISTINCT contest_id,participant FROM dsa_contest_submissions
), accepted_per_problem AS (
    SELECT DISTINCT ON (contest_id,participant,problem_id)
           contest_id,participant,problem_id,submitted_at
    FROM dsa_contest_submissions
    WHERE verdict='Accepted'
    ORDER BY contest_id,participant,problem_id,submitted_at
)
SELECT pr.contest_id,pr.participant,
       count(ap.problem_id) AS solved_problems,
       coalesce(sum(p.points),0) AS accepted_points,
       min(ap.submitted_at) AS first_accepted_at
FROM participant_rows pr
LEFT JOIN accepted_per_problem ap USING(contest_id,participant)
LEFT JOIN dsa_contest_problems p USING(problem_id)
GROUP BY pr.contest_id,pr.participant;

CREATE TABLE IF NOT EXISTS dsa_algorithm_benchmarks(
    benchmark_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    algorithm_name TEXT NOT NULL,
    input_size BIGINT NOT NULL CHECK(input_size>=0),
    elapsed_microseconds BIGINT NOT NULL CHECK(elapsed_microseconds>=0),
    peak_memory_kb BIGINT CHECK(peak_memory_kb IS NULL OR peak_memory_kb>=0),
    language TEXT NOT NULL,
    notes TEXT,
    measured_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_dsa_benchmarks_algorithm_size
    ON dsa_algorithm_benchmarks(algorithm_name,input_size,measured_at DESC);

SELECT algorithm_name,language,input_size,
       round(avg(elapsed_microseconds),1) AS average_microseconds,
       min(elapsed_microseconds) AS best_microseconds,
       max(elapsed_microseconds) AS worst_microseconds
FROM dsa_algorithm_benchmarks
GROUP BY algorithm_name,language,input_size
ORDER BY algorithm_name,input_size;
