-- PostgreSQL runs this file once, the first time the database starts empty.

CREATE TABLE applications (
    id         INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company    VARCHAR(100) NOT NULL,
    role       VARCHAR(100) NOT NULL,
    applied_on DATE NOT NULL,
    status     VARCHAR(20) NOT NULL
               CHECK (status IN ('Applied', 'Interview', 'Offer', 'Rejected')),
    replied_on DATE,

    -- "Applied" means no reply yet. Every other status needs a reply date.
    CHECK ((status = 'Applied') = (replied_on IS NULL)),
    CHECK (replied_on >= applied_on)
);

-- "Ghosted" is not stored. The backend works it out from applied_on,
-- so it is always correct for today's date.
