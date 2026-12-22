-- Name: CHHEM SOPHEA
-- ID: e20230596
-- Group: I4-GIC-A

-- Concept test: load balancing
-- Make the list of databases.
USE cafeteria_a03;
DROP TABLE IF EXISTS db_endpoints;

CREATE TABLE db_endpoints (
  endpoint_name VARCHAR(10) PRIMARY KEY,
  endpoint_role VARCHAR(10) NOT NULL,
  endpoint_status VARCHAR(15) NOT NULL
);

INSERT INTO db_endpoints VALUES
  ('MASTER', 'WRITE', 'AVAILABLE'),
  ('R1', 'READ', 'AVAILABLE'),
  ('R2', 'READ', 'AVAILABLE');


-- Send a read. This picks one available reader at random. 
-- If there is none, it says UNAVAILABLE. Test run about 5 times :>.
SELECT IFNULL(
  (SELECT endpoint_name FROM db_endpoints
   WHERE endpoint_role = 'READ' AND endpoint_status = 'AVAILABLE'
   ORDER BY RAND() LIMIT 1),
  'UNAVAILABLE') AS read_goes_to;

-- Turn off both readers. Then copy the SELECT from step 2 under it and run it again.
UPDATE db_endpoints SET endpoint_status = 'UNAVAILABLE'
WHERE endpoint_name IN ('R1', 'R2');

-- Send a write. It still works, because MASTER is still on.
SELECT endpoint_name AS write_goes_to
FROM db_endpoints
WHERE endpoint_role = 'WRITE' AND endpoint_status = 'AVAILABLE';





