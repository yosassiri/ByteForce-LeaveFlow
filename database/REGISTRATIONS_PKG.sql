CREATE OR REPLACE PACKAGE REGISTRATIONS_PKG AS

    PROCEDURE Create_Registration(
        p_event_id IN NUMBER,
        p_user_id  IN NUMBER
    );

    PROCEDURE Get_Booking_By_Reference(p_ref_number IN VARCHAR2);

    PROCEDURE Get_User_Bookings(p_user_id IN NUMBER);

    PROCEDURE Update_Registration_Status(
        p_reg_id IN NUMBER,
        p_status IN REGISTRATIONS.STATUS%TYPE
    );

    PROCEDURE Get_All_Registrations;

END REGISTRATIONS_PKG;
/


CREATE OR REPLACE PACKAGE BODY REGISTRATIONS_PKG AS

    PROCEDURE Create_Registration(
        p_event_id IN NUMBER,
        p_user_id  IN NUMBER
    ) AS
        v_existing_id     NUMBER;
        v_existing_status VARCHAR2(20);
        v_reg_open        NUMBER;
        v_event_status    VARCHAR2(20);
        v_rem_seats       NUMBER;
        v_price           NUMBER(10, 2);
        c_booking         SYS_REFCURSOR;
    BEGIN
        BEGIN
            SELECT REGISTRATION_ID, STATUS
            INTO v_existing_id, v_existing_status
            FROM REGISTRATIONS
            WHERE EVENT_ID = p_event_id AND USER_ID = p_user_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_existing_id := NULL;
        END;

        IF v_existing_id IS NOT NULL THEN

            IF v_existing_status = 'CONFIRMED' THEN
                RAISE_APPLICATION_ERROR(-20004, 'You are already registered for this event.');
            ELSE

                SELECT REGISTRATION_OPEN, EVENT_STATUS, REMAINING_SEATS, PRICE
                INTO v_reg_open, v_event_status, v_rem_seats, v_price
                FROM EVENTS
                WHERE EVENT_ID = p_event_id;

                IF v_reg_open = 0 OR v_event_status IN ('COMPLETED', 'CANCELLED') THEN
                    RAISE_APPLICATION_ERROR(-20002, 'Registration for this event is currently closed.');
                END IF;

                IF v_rem_seats <= 0 THEN
                    RAISE_APPLICATION_ERROR(-20003,'Sorry, there are no seats left for this event.');
                END IF;

                UPDATE REGISTRATIONS
                SET STATUS            = 'CONFIRMED',
                    REGISTRATION_DATE = CURRENT_TIMESTAMP,
                    FEE_AMOUNT        = v_price
                WHERE REGISTRATION_ID = v_existing_id;
            END IF;
        ELSE
            INSERT INTO REGISTRATIONS (EVENT_ID, USER_ID, STATUS)
            VALUES (p_event_id, p_user_id, 'CONFIRMED')
            RETURNING REGISTRATION_ID INTO v_existing_id;
        END IF;

        COMMIT;

        OPEN c_booking FOR
            SELECT r.REGISTRATION_ID,
                   r.REFERENCE_NUMBER,
                   r.REGISTRATION_DATE,
                   r.STATUS,
                   r.FEE_AMOUNT,
                   u.USER_ID,
                   u.FULL_NAME AS ATTENDEE_NAME,
                   u.EMAIL AS ATTENDEE_EMAIL,
                   u.PHONE AS ATTENDEE_PHONE,
                   e.EVENT_ID,
                   e.TITLE AS EVENT_TITLE,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.END_TIME,
                   e.LOCATION,
                   c.NAME AS CATEGORY_NAME,
                   o.NAME AS ORGANIZER_NAME
            FROM REGISTRATIONS r
            JOIN USERS u      ON r.USER_ID = u.USER_ID
            JOIN EVENTS e     ON r.EVENT_ID = e.EVENT_ID
            JOIN CATEGORIES c ON e.CATEGORY_ID = c.CATEGORY_ID
            JOIN ORGANIZERS o ON e.ORGANIZER_ID = o.ORGANIZER_ID
            WHERE r.REGISTRATION_ID = v_existing_id;

        DBMS_SQL.RETURN_RESULT(c_booking);
    END Create_Registration;

    PROCEDURE Get_Booking_By_Reference(p_ref_number IN VARCHAR2) AS
        c_booking SYS_REFCURSOR;
    BEGIN
        OPEN c_booking FOR
            SELECT r.REGISTRATION_ID,
                   r.REFERENCE_NUMBER,
                   r.REGISTRATION_DATE,
                   r.STATUS,
                   r.FEE_AMOUNT,
                   u.USER_ID,
                   u.FULL_NAME AS ATTENDEE_NAME,
                   u.EMAIL AS ATTENDEE_EMAIL,
                   u.PHONE AS ATTENDEE_PHONE,
                   e.EVENT_ID,
                   e.TITLE AS EVENT_TITLE,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.END_TIME,
                   e.LOCATION,
                   c.NAME AS CATEGORY_NAME,
                   o.NAME AS ORGANIZER_NAME
            FROM REGISTRATIONS r
            JOIN USERS u      ON r.USER_ID = u.USER_ID
            JOIN EVENTS e     ON r.EVENT_ID = e.EVENT_ID
            JOIN CATEGORIES c ON e.CATEGORY_ID = c.CATEGORY_ID
            JOIN ORGANIZERS o ON e.ORGANIZER_ID = o.ORGANIZER_ID
            WHERE UPPER(r.REFERENCE_NUMBER) = UPPER(p_ref_number);

        DBMS_SQL.RETURN_RESULT(c_booking);
    END Get_Booking_By_Reference;

    PROCEDURE Get_User_Bookings(p_user_id IN NUMBER) AS
        c_user_bookings SYS_REFCURSOR;
    BEGIN
        OPEN c_user_bookings FOR
            SELECT r.REGISTRATION_ID,
                   r.REFERENCE_NUMBER,
                   r.REGISTRATION_DATE,
                   r.STATUS,
                   r.FEE_AMOUNT,
                   e.EVENT_ID,
                   e.TITLE AS EVENT_TITLE,
                   t.TYPE_NAME AS EVENT_TYPE,
                   c.NAME AS CATEGORY_NAME,
                   e.EVENT_DATE,
                   e.START_TIME,
                   e.LOCATION,
                   e.EVENT_STATUS,
                   e.IMAGE_URL
            FROM REGISTRATIONS r
            JOIN EVENTS e      ON r.EVENT_ID = e.EVENT_ID
            JOIN EVENT_TYPES t ON e.TYPE_ID = t.TYPE_ID
            JOIN CATEGORIES c  ON e.CATEGORY_ID = c.CATEGORY_ID
            WHERE r.USER_ID = p_user_id
            ORDER BY r.REGISTRATION_DATE DESC;

        DBMS_SQL.RETURN_RESULT(c_user_bookings);
    END Get_User_Bookings;

    PROCEDURE Update_Registration_Status(
        p_reg_id IN NUMBER,
        p_status IN REGISTRATIONS.STATUS%TYPE
    ) AS
    BEGIN
        UPDATE REGISTRATIONS
        SET STATUS = UPPER(p_status)
        WHERE REGISTRATION_ID = p_reg_id;
        COMMIT;
    END Update_Registration_Status;

    PROCEDURE Get_All_Registrations AS
        c_all_reg SYS_REFCURSOR;
    BEGIN
        OPEN c_all_reg FOR
            SELECT r.REGISTRATION_ID,
                   r.REFERENCE_NUMBER,
                   r.REGISTRATION_DATE,
                   r.STATUS,
                   r.FEE_AMOUNT,
                   u.USER_ID,
                   u.FULL_NAME AS ATTENDEE_NAME,
                   u.EMAIL AS ATTENDEE_EMAIL,
                   u.PHONE AS ATTENDEE_PHONE,
                   e.EVENT_ID,
                   e.TITLE AS EVENT_TITLE,
                   e.EVENT_DATE
            FROM REGISTRATIONS r
            JOIN USERS u  ON r.USER_ID = u.USER_ID
            JOIN EVENTS e ON r.EVENT_ID = e.EVENT_ID
            ORDER BY r.REGISTRATION_DATE DESC;

        DBMS_SQL.RETURN_RESULT(c_all_reg);
    END Get_All_Registrations;

END REGISTRATIONS_PKG;
/