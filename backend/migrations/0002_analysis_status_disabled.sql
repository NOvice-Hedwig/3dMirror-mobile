-- Photo analysis can be turned off (PHOTO_ANALYSIS_PROVIDER=disabled). Each analyze request
-- is then stored with status 'disabled': the photos were kept on the server and sent nowhere.
-- A 'disabled' row has no values, which body_analyses_values_match_status already requires
-- of every status other than 'ok'.

ALTER TABLE body_analyses DROP CONSTRAINT body_analyses_status_check;
ALTER TABLE body_analyses ADD CONSTRAINT body_analyses_status_check
    CHECK (status IN ('ok', 'unavailable', 'failed', 'disabled'));
