-- Optional demo data with fictional companies. Dates are relative to today,
-- so the demo looks right on any day. Running it again adds the rows again.

INSERT INTO applications (company, role, applied_on, status, replied_on) VALUES
    ('Blue Kettle Labs',   'DevOps Intern',       CURRENT_DATE - 45, 'Applied',   NULL),
    ('Paper Lantern Soft', 'Backend Intern',      CURRENT_DATE - 30, 'Applied',   NULL),
    ('Northgate Systems',  'Cloud Intern',        CURRENT_DATE - 28, 'Interview', CURRENT_DATE - 20),
    ('Orchard Analytics',  'Junior Developer',    CURRENT_DATE - 25, 'Rejected',  CURRENT_DATE - 13),
    ('Copper Fox Studio',  'Frontend Intern',     CURRENT_DATE - 18, 'Offer',     CURRENT_DATE - 14),
    ('Riverstone Tech',    'System Admin Intern', CURRENT_DATE - 4,  'Applied',   NULL);
