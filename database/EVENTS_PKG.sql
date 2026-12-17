
CREATE OR REPLACE PACKAGE EVENTS_PKG AS

    PROCEDURE Get_All_Event_Types;

    PROCEDURE Get_All_Events;

    PROCEDURE Get_Event_By_Id(p_id IN NUMBER);

    PROCEDURE Get_Upcoming_Events;

    PROCEDURE Get_Featured_Workshops;

    PROCEDURE Search_And_Filter_Events(
        p_keyword     IN VARCHAR2 DEFAULT NULL,
        p_category_id IN NUMBER   DEFAULT NULL,
        p_type_id     IN NUMBER   DEFAULT NULL,
        p_event_date  IN DATE     DEFAULT NULL,
        p_location    IN VARCHAR2 DEFAULT NULL,
        p_max_price   IN NUMBER   DEFAULT NULL,
        p_sort_by     IN VARCHAR2 DEFAULT 'DATE'
    );

    PROCEDURE Create_Event(
        p_title             IN EVENTS.TITLE%TYPE,
        p_description       IN EVENTS.DESCRIPTION%TYPE,
        p_type_id           IN EVENTS.TYPE_ID%TYPE,
        p_category_id       IN EVENTS.CATEGORY_ID%TYPE,
        p_organizer_id      IN EVENTS.ORGANIZER_ID%TYPE,
        p_event_date        IN EVENTS.EVENT_DATE%TYPE,
        p_start_time        IN EVENTS.START_TIME%TYPE,
        p_end_time          IN EVENTS.END_TIME%TYPE,
        p_location          IN EVENTS.LOCATION%TYPE,
        p_price             IN EVENTS.PRICE%TYPE,
        p_max_capacity      IN EVENTS.MAX_CAPACITY%TYPE,
        p_requirements      IN EVENTS.REQUIREMENTS%TYPE,
        p_image_url         IN EVENTS.IMAGE_URL%TYPE DEFAULT 'assets/images/default-event.jpg',
        p_is_featured       IN EVENTS.IS_FEATURED%TYPE DEFAULT 0,
        p_registration_open IN EVENTS.REGISTRATION_OPEN%TYPE DEFAULT 1
    );


    PROCEDURE Update_Event(
        p_id                IN NUMBER,
        p_title             IN EVENTS.TITLE%TYPE,
        p_description       IN EVENTS.DESCRIPTION%TYPE,
        p_type_id           IN EVENTS.TYPE_ID%TYPE,
        p_category_id       IN EVENTS.CATEGORY_ID%TYPE,
        p_organizer_id      IN EVENTS.ORGANIZER_ID%TYPE,
        p_event_date        IN EVENTS.EVENT_DATE%TYPE,
        p_start_time        IN EVENTS.START_TIME%TYPE,
        p_end_time          IN EVENTS.END_TIME%TYPE,
        p_location          IN EVENTS.LOCATION%TYPE,
        p_price             IN EVENTS.PRICE%TYPE,
        p_max_capacity      IN EVENTS.MAX_CAPACITY%TYPE,
        p_requirements      IN EVENTS.REQUIREMENTS%TYPE,
        p_image_url         IN EVENTS.IMAGE_URL%TYPE,
        p_is_featured       IN EVENTS.IS_FEATURED%TYPE,
        p_event_status      IN EVENTS.EVENT_STATUS%TYPE,
        p_registration_open IN EVENTS.REGISTRATION_OPEN%TYPE
    );

    PROCEDURE Delete_Event(p_id IN NUMBER);

END EVENTS_PKG;
/


CREATE OR REPLACE PACKAGE BODY EVENTS_PKG AS

    PROCEDURE Get_All_Event_Types AS
        c_types SYS_REFCURSOR;
    BEGIN
        OPEN c_types FOR
            SELECT TYPE_ID, TYPE_NAME
            FROM EVENT_TYPES
            ORDER BY TYPE_ID;

        DBMS_SQL.RETURN_RESULT(c_types);
    END Get_All_Event_Types;

    PROCEDURE Get_All_Events AS
        c_events SYS_REFCURSOR;
    BEGIN
        OPEN c_events FOR
            SELECT e.EVENT_ID,
                   e.TITLE,
                   e.DESCRIPTION,
                   e.TYPE_ID,
                   t.TYPE_NAME,
                   e.CATEGORY_ID,
                   c.NAME AS CATEGORY_NAME,
                   e.ORGANIZER_ID,
                   o.NAME AS ORGANIZER_NAME,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.END_TIME,
                   e.LOCATION,
                   e.PRICE,
                   e.MAX_CAPACITY,
                   e.REMAINING_SEATS,
                   e.REQUIREMENTS,
                   e.IMAGE_URL,
                   e.IS_FEATURED,
                   e.EVENT_STATUS,
                   e.REGISTRATION_OPEN,
                   e.CREATED_AT
            FROM EVENTS e
            JOIN EVENT_TYPES t ON e.TYPE_ID = t.TYPE_ID
            JOIN CATEGORIES c  ON e.CATEGORY_ID = c.CATEGORY_ID
            JOIN ORGANIZERS o  ON e.ORGANIZER_ID = o.ORGANIZER_ID
            ORDER BY e.EVENT_DATE ASC;

        DBMS_SQL.RETURN_RESULT(c_events);
    END Get_All_Events;

    PROCEDURE Get_Event_By_Id(p_id IN NUMBER) AS
        c_event SYS_REFCURSOR;
    BEGIN
        OPEN c_event FOR
            SELECT e.EVENT_ID,
                   e.TITLE,
                   e.DESCRIPTION,
                   e.TYPE_ID,
                   t.TYPE_NAME,
                   e.CATEGORY_ID,
                   c.NAME AS CATEGORY_NAME,
                   e.ORGANIZER_ID,
                   o.NAME AS ORGANIZER_NAME,
                   o.EMAIL AS ORGANIZER_EMAIL,
                   o.PHONE AS ORGANIZER_PHONE,
                   o.BIO AS ORGANIZER_BIO,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.END_TIME,
                   e.LOCATION,
                   e.PRICE,
                   e.MAX_CAPACITY,
                   e.REMAINING_SEATS,
                   e.REQUIREMENTS,
                   e.IMAGE_URL,
                   e.IS_FEATURED,
                   e.EVENT_STATUS,
                   e.REGISTRATION_OPEN,
                   e.CREATED_AT
            FROM EVENTS e
            JOIN EVENT_TYPES t ON e.TYPE_ID = t.TYPE_ID
            JOIN CATEGORIES c  ON e.CATEGORY_ID = c.CATEGORY_ID
            JOIN ORGANIZERS o  ON e.ORGANIZER_ID = o.ORGANIZER_ID
            WHERE e.EVENT_ID = p_id;

        DBMS_SQL.RETURN_RESULT(c_event);
    END Get_Event_By_Id;

    PROCEDURE Get_Upcoming_Events AS
        c_upcoming SYS_REFCURSOR;
    BEGIN
        OPEN c_upcoming FOR
            SELECT e.EVENT_ID,
                   e.TITLE,
                   t.TYPE_NAME,
                   c.NAME AS CATEGORY_NAME,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.LOCATION,
                   e.PRICE,
                   e.REMAINING_SEATS,
                   e.IMAGE_URL,
                   e.REGISTRATION_OPEN
            FROM EVENTS e
            JOIN EVENT_TYPES t ON e.TYPE_ID = t.TYPE_ID
            JOIN CATEGORIES c  ON e.CATEGORY_ID = c.CATEGORY_ID
            WHERE e.EVENT_STATUS = 'UPCOMING'
            ORDER BY e.EVENT_DATE ASC
            FETCH FIRST 6 ROWS ONLY;

        DBMS_SQL.RETURN_RESULT(c_upcoming);
    END Get_Upcoming_Events;

    PROCEDURE Get_Featured_Workshops AS
        c_featured SYS_REFCURSOR;
    BEGIN
        OPEN c_featured FOR
            SELECT e.EVENT_ID,
                   e.TITLE,
                   t.TYPE_NAME,
                   c.NAME AS CATEGORY_NAME,
                   o.NAME AS ORGANIZER_NAME,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.LOCATION,
                   e.PRICE,
                   e.REMAINING_SEATS,
                   e.IMAGE_URL,
                   e.REGISTRATION_OPEN
            FROM EVENTS e
            JOIN EVENT_TYPES t ON e.TYPE_ID = t.TYPE_ID
            JOIN CATEGORIES c  ON e.CATEGORY_ID = c.CATEGORY_ID
            JOIN ORGANIZERS o  ON e.ORGANIZER_ID = o.ORGANIZER_ID
            WHERE UPPER(t.TYPE_NAME) = 'WORKSHOP'
              AND e.IS_FEATURED = 1
              AND e.EVENT_STATUS = 'UPCOMING'
            ORDER BY e.EVENT_DATE ASC;

        DBMS_SQL.RETURN_RESULT(c_featured);
    END Get_Featured_Workshops;

    PROCEDURE Search_And_Filter_Events(
        p_keyword     IN VARCHAR2 DEFAULT NULL,
        p_category_id IN NUMBER   DEFAULT NULL,
        p_type_id     IN NUMBER   DEFAULT NULL,
        p_event_date  IN DATE     DEFAULT NULL,
        p_location    IN VARCHAR2 DEFAULT NULL,
        p_max_price   IN NUMBER   DEFAULT NULL,
        p_sort_by     IN VARCHAR2 DEFAULT 'DATE'
    ) AS
        c_filtered SYS_REFCURSOR;
    BEGIN
        OPEN c_filtered FOR
            SELECT e.EVENT_ID,
                   e.TITLE,
                   e.DESCRIPTION,
                   e.TYPE_ID,
                   t.TYPE_NAME,
                   e.CATEGORY_ID,
                   c.NAME AS CATEGORY_NAME,
                   e.ORGANIZER_ID,
                   o.NAME AS ORGANIZER_NAME,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.END_TIME,
                   e.LOCATION,
                   e.PRICE,
                   e.MAX_CAPACITY,
                   e.REMAINING_SEATS,
                   e.IMAGE_URL,
                   e.IS_FEATURED,
                   e.EVENT_STATUS,
                   e.REGISTRATION_OPEN
            FROM EVENTS e
            JOIN EVENT_TYPES t ON e.TYPE_ID = t.TYPE_ID
            JOIN CATEGORIES c  ON e.CATEGORY_ID = c.CATEGORY_ID
            JOIN ORGANIZERS o  ON e.ORGANIZER_ID = o.ORGANIZER_ID
            WHERE (p_keyword IS NULL 
                   OR LOWER(e.TITLE) LIKE '%' || LOWER(p_keyword) || '%' 
                   OR DBMS_LOB.INSTR(LOWER(e.DESCRIPTION), LOWER(p_keyword)) > 0)
              AND (p_category_id IS NULL OR e.CATEGORY_ID = p_category_id)
              AND (p_type_id IS NULL     OR e.TYPE_ID = p_type_id)
              AND (p_event_date IS NULL  OR TRUNC(e.EVENT_DATE) = TRUNC(p_event_date))
              AND (p_location IS NULL    OR LOWER(e.LOCATION) LIKE '%' || LOWER(p_location) || '%')
              AND (p_max_price IS NULL   OR e.PRICE <= p_max_price)
            ORDER BY
                CASE WHEN UPPER(p_sort_by) = 'NAME' THEN e.TITLE END ASC,
                CASE WHEN UPPER(p_sort_by) = 'DATE' OR p_sort_by IS NULL THEN e.EVENT_DATE END ASC;

        DBMS_SQL.RETURN_RESULT(c_filtered);
    END Search_And_Filter_Events;

    PROCEDURE Create_Event(
        p_title             IN EVENTS.TITLE%TYPE,
        p_description       IN EVENTS.DESCRIPTION%TYPE,
        p_type_id           IN EVENTS.TYPE_ID%TYPE,
        p_category_id       IN EVENTS.CATEGORY_ID%TYPE,
        p_organizer_id      IN EVENTS.ORGANIZER_ID%TYPE,
        p_event_date        IN EVENTS.EVENT_DATE%TYPE,
        p_start_time        IN EVENTS.START_TIME%TYPE,
        p_end_time          IN EVENTS.END_TIME%TYPE,
        p_location          IN EVENTS.LOCATION%TYPE,
        p_price             IN EVENTS.PRICE%TYPE,
        p_max_capacity      IN EVENTS.MAX_CAPACITY%TYPE,
        p_requirements      IN EVENTS.REQUIREMENTS%TYPE,
        p_image_url         IN EVENTS.IMAGE_URL%TYPE DEFAULT 'assets/images/default-event.jpg',
        p_is_featured       IN EVENTS.IS_FEATURED%TYPE DEFAULT 0,
        p_registration_open IN EVENTS.REGISTRATION_OPEN%TYPE DEFAULT 1
    ) AS
    BEGIN
        INSERT INTO EVENTS (
            TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
            EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
            MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
            IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
        ) VALUES (
            p_title, p_description, p_type_id, p_category_id, p_organizer_id,
            p_event_date, p_start_time, p_end_time, p_location, NVL(p_price, 0),
            p_max_capacity, p_max_capacity, p_requirements,
            NVL(p_image_url, 'assets/images/default-event.jpg'),
            NVL(p_is_featured, 0), 'UPCOMING', NVL(p_registration_open, 1)
        );
        COMMIT;
    END Create_Event;

    PROCEDURE Update_Event(
        p_id                IN NUMBER,
        p_title             IN EVENTS.TITLE%TYPE,
        p_description       IN EVENTS.DESCRIPTION%TYPE,
        p_type_id           IN EVENTS.TYPE_ID%TYPE,
        p_category_id       IN EVENTS.CATEGORY_ID%TYPE,
        p_organizer_id      IN EVENTS.ORGANIZER_ID%TYPE,
        p_event_date        IN EVENTS.EVENT_DATE%TYPE,
        p_start_time        IN EVENTS.START_TIME%TYPE,
        p_end_time          IN EVENTS.END_TIME%TYPE,
        p_location          IN EVENTS.LOCATION%TYPE,
        p_price             IN EVENTS.PRICE%TYPE,
        p_max_capacity      IN EVENTS.MAX_CAPACITY%TYPE,
        p_requirements      IN EVENTS.REQUIREMENTS%TYPE,
        p_image_url         IN EVENTS.IMAGE_URL%TYPE,
        p_is_featured       IN EVENTS.IS_FEATURED%TYPE,
        p_event_status      IN EVENTS.EVENT_STATUS%TYPE,
        p_registration_open IN EVENTS.REGISTRATION_OPEN%TYPE
    ) AS
    BEGIN
        UPDATE EVENTS
        SET TITLE             = p_title,
            DESCRIPTION       = p_description,
            TYPE_ID           = p_type_id,
            CATEGORY_ID       = p_category_id,
            ORGANIZER_ID      = p_organizer_id,
            EVENT_DATE        = p_event_date,
            START_TIME        = p_start_time,
            END_TIME          = p_end_time,
            LOCATION          = p_location,
            PRICE             = p_price,
            MAX_CAPACITY      = p_max_capacity,
            REQUIREMENTS      = p_requirements,
            IMAGE_URL         = NVL(p_image_url, IMAGE_URL),
            IS_FEATURED       = p_is_featured,
            EVENT_STATUS      = p_event_status,
            REGISTRATION_OPEN = p_registration_open
        WHERE EVENT_ID = p_id;
        COMMIT;
    END Update_Event;

    PROCEDURE Delete_Event(p_id IN NUMBER) AS
    BEGIN
        DELETE FROM EVENTS WHERE EVENT_ID = p_id;
        COMMIT;
    END Delete_Event;

END EVENTS_PKG;
/