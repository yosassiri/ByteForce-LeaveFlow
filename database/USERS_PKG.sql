CREATE OR REPLACE PACKAGE USERS_PKG AS
    PROCEDURE Register_User(
        p_username      IN USERS.USERNAME%TYPE,
        p_full_name     IN USERS.FULL_NAME%TYPE,
        p_email         IN USERS.EMAIL%TYPE,
        p_phone         IN USERS.PHONE%TYPE,
        p_password_hash IN USERS.PASSWORD_HASH%TYPE,
        p_role_id       IN USERS.ROLE_ID%TYPE DEFAULT 2
    );

    PROCEDURE Login_User(p_login_input IN VARCHAR2);

    PROCEDURE Get_All_Attendees;

    PROCEDURE Get_User_By_Id(p_id IN NUMBER);

    PROCEDURE Update_User(
        p_id        IN NUMBER,
        p_username  IN USERS.USERNAME%TYPE,
        p_full_name IN USERS.FULL_NAME%TYPE,
        p_email     IN USERS.EMAIL%TYPE,
        p_phone     IN USERS.PHONE%TYPE
    );

    PROCEDURE Delete_User(p_id IN NUMBER);
END USERS_PKG;
/


CREATE OR REPLACE PACKAGE BODY USERS_PKG AS

    PROCEDURE Register_User(
        p_username      IN USERS.USERNAME%TYPE,
        p_full_name     IN USERS.FULL_NAME%TYPE,
        p_email         IN USERS.EMAIL%TYPE,
        p_phone         IN USERS.PHONE%TYPE,
        p_password_hash IN USERS.PASSWORD_HASH%TYPE,
        p_role_id       IN USERS.ROLE_ID%TYPE DEFAULT 2
    ) AS
    BEGIN
        INSERT INTO USERS (USERNAME, FULL_NAME, EMAIL, PHONE, PASSWORD_HASH, ROLE_ID)
        VALUES (p_username, p_full_name, p_email, p_phone, p_password_hash, NVL(p_role_id, 2));
        COMMIT;
    END Register_User;

    PROCEDURE Login_User(p_login_input IN VARCHAR2) AS
        c_user SYS_REFCURSOR;
    BEGIN
        OPEN c_user FOR
            SELECT u.USER_ID,
                   u.USERNAME,
                   u.FULL_NAME,
                   u.EMAIL,
                   u.PHONE,
                   u.PASSWORD_HASH,
                   u.ROLE_ID,
                   r.ROLE_NAME
            FROM USERS u
            JOIN ROLES r ON u.ROLE_ID = r.ROLE_ID
            WHERE LOWER(u.EMAIL) = LOWER(p_login_input)
               OR LOWER(u.USERNAME) = LOWER(p_login_input);

        DBMS_SQL.RETURN_RESULT(c_user);
    END Login_User;

    PROCEDURE Get_All_Attendees AS
        c_attendees SYS_REFCURSOR;
    BEGIN
        OPEN c_attendees FOR
            SELECT u.USER_ID,
                   u.USERNAME,
                   u.FULL_NAME,
                   u.EMAIL,
                   u.PHONE,
                   u.CREATED_AT,
                   COUNT(reg.REGISTRATION_ID) AS TOTAL_REGISTRATIONS
            FROM USERS u
            JOIN ROLES r ON u.ROLE_ID = r.ROLE_ID
            LEFT JOIN REGISTRATIONS reg ON u.USER_ID = reg.USER_ID
            WHERE r.ROLE_NAME = 'ATTENDEE'
            GROUP BY u.USER_ID, u.USERNAME, u.FULL_NAME, u.EMAIL, u.PHONE, u.CREATED_AT
            ORDER BY u.CREATED_AT DESC;

        DBMS_SQL.RETURN_RESULT(c_attendees);
    END Get_All_Attendees;

    PROCEDURE Get_User_By_Id(p_id IN NUMBER) AS
        c_user SYS_REFCURSOR;
    BEGIN
        OPEN c_user FOR
            SELECT u.USER_ID,
                   u.USERNAME,
                   u.FULL_NAME,
                   u.EMAIL,
                   u.PHONE,
                   u.ROLE_ID,
                   r.ROLE_NAME,
                   u.CREATED_AT
            FROM USERS u
            JOIN ROLES r ON u.ROLE_ID = r.ROLE_ID
            WHERE u.USER_ID = p_id;

        DBMS_SQL.RETURN_RESULT(c_user);
    END Get_User_By_Id;

    PROCEDURE Update_User(
        p_id        IN NUMBER,
        p_username  IN USERS.USERNAME%TYPE,
        p_full_name IN USERS.FULL_NAME%TYPE,
        p_email     IN USERS.EMAIL%TYPE,
        p_phone     IN USERS.PHONE%TYPE
    ) AS
    BEGIN
        UPDATE USERS
        SET USERNAME  = p_username,
            FULL_NAME = p_full_name,
            EMAIL     = p_email,
            PHONE     = p_phone
        WHERE USER_ID = p_id;
        COMMIT;
    END Update_User;

    PROCEDURE Delete_User(p_id IN NUMBER) AS
    BEGIN
        DELETE FROM USERS WHERE USER_ID = p_id;
        COMMIT;
    END Delete_User;

END USERS_PKG;
/