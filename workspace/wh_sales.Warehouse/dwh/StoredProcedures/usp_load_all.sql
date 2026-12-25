-- dwh.usp_load_all: entry point called by the pipeline pl_load after staging is loaded.

CREATE   PROCEDURE dwh.usp_load_all
AS
BEGIN
    SET NOCOUNT ON;

    EXEC dwh.usp_load_dimensions;
    EXEC dwh.usp_load_facts;
END;

GO