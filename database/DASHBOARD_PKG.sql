CREATE OR REPLACE PACKAGE DASHBOARD_PKG AS

    PROCEDURE Get_Dashboard_Summary;

    PROCEDURE Get_Registrations_By_Category;

    PROCEDURE Get_Limited_Seats_Events(p_threshold IN NUMBER DEFAULT 5);

END DASHBOARD_PKG;
/

CREATE OR REPLACE PACKAGE BODY DASHBOARD_PKG AS

    PROCEDURE Get_Dashboard_Summary AS
        c_summary SYS_REFCURSOR;
    BEGIN
        OPEN c_summary FOR
            SELECT
                (SELECT COUNT(*) FROM EVENTS) AS TOTAL_EVENTS,
                (SELECT COUNT(*) FROM CATEGORIES) AS TOTAL_CATEGORIES,
                (SELECT COUNT(*) FROM REGISTRATIONS WHERE STATUS = 'CONFIRMED') AS TOTAL_REGISTRATIONS,
                (SELECT COUNT(*) 
                 FROM USERS u 
                 JOIN ROLES r ON u.ROLE_ID = r.ROLE_ID 
                 WHERE r.ROLE_NAME = 'ATTENDEE') AS TOTAL_ATTENDEES,
                (SELECT COUNT(*) FROM EVENTS WHERE EVENT_STATUS = 'UPCOMING') AS UPCOMING_EVENTS,
                (SELECT COUNT(*) FROM EVENTS WHERE EVENT_STATUS = 'ONGOING') AS ONGOING_EVENTS,
                (SELECT COUNT(*) FROM EVENTS WHERE EVENT_STATUS = 'COMPLETED') AS COMPLETED_EVENTS
            FROM DUAL;

        DBMS_SQL.RETURN_RESULT(c_summary);
    END Get_Dashboard_Summary;


    PROCEDURE Get_Registrations_By_Category AS
        c_chart SYS_REFCURSOR;
    BEGIN
        OPEN c_chart FOR
            SELECT c.CATEGORY_ID,
                   c.NAME AS CATEGORY_NAME,
                   COUNT(r.REGISTRATION_ID) AS REGISTRATIONS_COUNT
            FROM CATEGORIES c
            LEFT JOIN EVENTS e        ON c.CATEGORY_ID = e.CATEGORY_ID
            LEFT JOIN REGISTRATIONS r ON e.EVENT_ID = r.EVENT_ID AND r.STATUS = 'CONFIRMED'
            GROUP BY c.CATEGORY_ID, c.NAME
            ORDER BY REGISTRATIONS_COUNT DESC;

        DBMS_SQL.RETURN_RESULT(c_chart);
    END Get_Registrations_By_Category;

    PROCEDURE Get_Limited_Seats_Events(p_threshold IN NUMBER DEFAULT 5) AS
        c_limited SYS_REFCURSOR;
    BEGIN
        OPEN c_limited FOR
            SELECT e.EVENT_ID,
                   e.TITLE,
                   c.NAME AS CATEGORY_NAME,
                   e.EVENT_DATE,
                   e.LOCATION,
                   e.MAX_CAPACITY,
                   e.REMAINING_SEATS
            FROM EVENTS e
            JOIN CATEGORIES c ON e.CATEGORY_ID = c.CATEGORY_ID
            WHERE e.EVENT_STATUS = 'UPCOMING'
              AND e.REMAINING_SEATS > 0
              AND e.REMAINING_SEATS <= NVL(p_threshold, 5)
            ORDER BY e.REMAINING_SEATS ASC;

        DBMS_SQL.RETURN_RESULT(c_limited);
    END Get_Limited_Seats_Events;

END DASHBOARD_PKG;
/