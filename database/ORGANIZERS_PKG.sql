CREATE OR REPLACE PACKAGE ORGANIZERS_PKG
AS
    PROCEDURE Get_All_Organizers;
    PROCEDURE Get_Organizer_By_Id(org_id IN NUMBER);
    PROCEDURE Create_Organizer(
        p_name  IN organizers.name%TYPE,
        p_email IN organizers.email%TYPE,
        p_phone IN organizers.phone%TYPE,
        p_bio   IN organizers.bio%TYPE
    );
    PROCEDURE Update_Organizer(
        p_id    IN NUMBER,
        p_name  IN organizers.name%TYPE,
        p_email IN organizers.email%TYPE,
        p_phone IN organizers.phone%TYPE,
        p_bio   IN organizers.bio%TYPE
    );
    PROCEDURE Delete_Organizer(p_id IN NUMBER);
END ORGANIZERS_PKG;
/

CREATE OR REPLACE PACKAGE BODY ORGANIZERS_PKG AS

    PROCEDURE Get_All_Organizers AS
        c_all SYS_REFCURSOR;
    BEGIN 
        OPEN c_all FOR SELECT * FROM ORGANIZERS;
        DBMS_SQL.RETURN_RESULT(c_all);
    END Get_All_Organizers;

    PROCEDURE Get_Organizer_By_Id(org_id IN NUMBER) AS
        c_all SYS_REFCURSOR;
    BEGIN
        OPEN c_all FOR SELECT * FROM organizers WHERE organizers.organizer_id = org_id;
        DBMS_SQL.RETURN_RESULT(c_all);
    END Get_Organizer_By_Id;

    PROCEDURE Create_Organizer(
        p_name  IN organizers.name%TYPE,
        p_email IN organizers.email%TYPE,
        p_phone IN organizers.phone%TYPE,
        p_bio   IN organizers.bio%TYPE
    ) AS
    BEGIN
        INSERT INTO organizers VALUES (DEFAULT, p_name, p_email, p_phone, p_bio);
        COMMIT;
    END Create_Organizer;

    PROCEDURE Update_Organizer(
        p_id    IN NUMBER,
        p_name  IN organizers.name%TYPE,
        p_email IN organizers.email%TYPE,
        p_phone IN organizers.phone%TYPE,
        p_bio   IN organizers.bio%TYPE
    ) AS
    BEGIN
        UPDATE organizers 
        SET organizers.NAME  = p_name,
            organizers.EMAIL = p_email,
            organizers.PHONE = p_phone,
            organizers.BIO   = p_bio 
        WHERE organizers.organizer_id = p_id;
        COMMIT;
    END Update_Organizer;

    PROCEDURE Delete_Organizer(p_id IN NUMBER) AS
    BEGIN
        DELETE FROM organizers WHERE organizers.organizer_id = p_id;
        COMMIT;
    END Delete_Organizer;

END ORGANIZERS_PKG;
/