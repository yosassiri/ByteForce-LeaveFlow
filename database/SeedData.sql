SET DEFINE OFF;

-- =====================================================================
-- COMPLETE SEED DATA SCRIPT (EVENTORA DATABASE)
-- سكريبت تعبئة البيانات الشامل والموثوق لجميع الجداول
-- =====================================================================

-- خطوة 1: التأكد من وجود أعمدة DESCRIPTION و IMAGE_URL في جدول CATEGORIES
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE CATEGORIES ADD (DESCRIPTION VARCHAR2(500), IMAGE_URL VARCHAR2(500))';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

-- خطوة 2: تعطيل الـ Triggers مؤقتاً أثناء التعبئة لضمان عدم حدوث تعارضات
BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_SYNC_EVENT_CAPACITY DISABLE';
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_BEFORE_REGISTRATION DISABLE';
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_UPDATE_REMAINING_SEATS DISABLE';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

-- خطوة 3: تفريغ البيانات القديمة بالترتيب الصحيح
DELETE FROM REGISTRATIONS;
DELETE FROM EVENTS;
DELETE FROM USERS;
DELETE FROM ORGANIZERS;
DELETE FROM CATEGORIES;
DELETE FROM EVENT_TYPES;
DELETE FROM ROLES;
COMMIT;

-- خطوة 4: تعبئة جدول الأدوار (ROLES)
INSERT INTO ROLES (ROLE_ID, ROLE_NAME) VALUES (1, 'ADMIN');
INSERT INTO ROLES (ROLE_ID, ROLE_NAME) VALUES (2, 'ATTENDEE');

-- خطوة 5: تعبئة جدول أنواع الفعاليات (EVENT_TYPES)
INSERT INTO EVENT_TYPES (TYPE_ID, TYPE_NAME) VALUES (1, 'Conference');
INSERT INTO EVENT_TYPES (TYPE_ID, TYPE_NAME) VALUES (2, 'Workshop');
INSERT INTO EVENT_TYPES (TYPE_ID, TYPE_NAME) VALUES (3, 'Seminar');
INSERT INTO EVENT_TYPES (TYPE_ID, TYPE_NAME) VALUES (4, 'Hackathon');

-- خطوة 6: تعبئة جدول التصنيفات (CATEGORIES)
INSERT INTO CATEGORIES (CATEGORY_ID, NAME, IS_POPULAR, DESCRIPTION, IMAGE_URL)
VALUES (1, 'Technology', 1, 'Cutting-edge conferences on AI, cloud computing, cybersecurity, and modern software architectures.', 'https://images.unsplash.com/photo-1518770660439-4636190af475?w=600');

INSERT INTO CATEGORIES (CATEGORY_ID, NAME, IS_POPULAR, DESCRIPTION, IMAGE_URL)
VALUES (2, 'Business', 1, 'Executive leadership summits, strategic enterprise scaling, fintech dynamics, and growth clinics.', 'https://images.unsplash.com/photo-1507679799987-c73779587ccf?w=600');

INSERT INTO CATEGORIES (CATEGORY_ID, NAME, IS_POPULAR, DESCRIPTION, IMAGE_URL)
VALUES (3, 'Education', 1, 'Hands-on training academies, pedagogical frameworks, research roundtables, and technical bootcamps.', 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=600');

INSERT INTO CATEGORIES (CATEGORY_ID, NAME, IS_POPULAR, DESCRIPTION, IMAGE_URL)
VALUES (4, 'Arts', 0, 'Creative UI/UX design sprints, typography labs, visual storytelling, and digital product craft.', 'https://images.unsplash.com/photo-1561070791-2526d30994b5?w=600');

-- خطوة 7: تعبئة جدول المنظمين (ORGANIZERS)
INSERT INTO ORGANIZERS (ORGANIZER_ID, NAME, EMAIL, PHONE, BIO)
VALUES (1, 'Galaxy Training Center', 'info@galaxyco.org', '+96265000000', 'Premier training institution specializing in advanced technology and leadership masterclasses.');

INSERT INTO ORGANIZERS (ORGANIZER_ID, NAME, EMAIL, PHONE, BIO)
VALUES (2, 'Jordan Tech Community', 'community@jordantech.org', '+962791112233', 'Open professional community driving software engineering excellence and cloud adoption.');

INSERT INTO ORGANIZERS (ORGANIZER_ID, NAME, EMAIL, PHONE, BIO)
VALUES (3, 'Executive Leadership Forum', 'forum@leaders.jo', '+962788889900', 'Strategic management symposium fostering next-generation enterprise decision makers.');

-- خطوة 8: تعبئة جدول المستخدمين (USERS)
INSERT INTO USERS (USER_ID, USERNAME, FULL_NAME, EMAIL, PHONE, PASSWORD_HASH, ROLE_ID)
VALUES (1, 'admin', 'System Administrator', 'admin@galaxyco.org', '+962782979999', '123', 1);

INSERT INTO USERS (USER_ID, USERNAME, FULL_NAME, EMAIL, PHONE, PASSWORD_HASH, ROLE_ID)
VALUES (2, 'ahmad_m', 'Ahmad Al-Masri', 'ahmad@example.com', '+962790001111', '123', 2);

INSERT INTO USERS (USER_ID, USERNAME, FULL_NAME, EMAIL, PHONE, PASSWORD_HASH, ROLE_ID)
VALUES (3, 'sara_k', 'Sara Khalil', 'sara@example.com', '+962770002222', '123', 2);

INSERT INTO USERS (USER_ID, USERNAME, FULL_NAME, EMAIL, PHONE, PASSWORD_HASH, ROLE_ID)
VALUES (4, 'omar_r', 'Omar Rawashdeh', 'omar@example.com', '+962793334444', '123', 2);

INSERT INTO USERS (USER_ID, USERNAME, FULL_NAME, EMAIL, PHONE, PASSWORD_HASH, ROLE_ID)
VALUES (5, 'nour_h', 'Nour Haddad', 'nour@example.com', '+962785556677', '123', 2);

-- خطوة 9: تعبئة جدول الفعاليات (EVENTS)
INSERT INTO EVENTS (
    EVENT_ID, TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
    EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
    MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
    IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
) VALUES (
    1,
    'Full-Stack Development with ASP.NET Core and Angular',
    'Comprehensive hands-on workshop covering RESTful APIs with C# and .NET 8/9, Oracle Database integration using Dapper, and enterprise frontend architecture with Angular standalone components.',
    2, 1, 1,
    TO_DATE('2026-12-05', 'YYYY-MM-DD'), '10:00 AM', '03:00 PM', 'Amman - King Hussein Business Park',
    25.00, 30, 3,
    'Basic understanding of object-oriented programming (OOP) and C# or TypeScript.',
    'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?w=800',
    1, 'UPCOMING', 1
);

INSERT INTO EVENTS (
    EVENT_ID, TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
    EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
    MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
    IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
) VALUES (
    2,
    'AI and Generative Deep Learning Summit 2026',
    'The premier AI and machine learning summit featuring LLM architectures, generative AI deployment in enterprise workloads, and edge computing innovations.',
    1, 1, 1,
    TO_DATE('2026-12-12', 'YYYY-MM-DD'), '09:00 AM', '05:00 PM', 'Amman - Grand Hyatt Hotel',
    0.00, 150, 42,
    'Open to all developers, data enthusiasts, and engineers interested in AI.',
    'https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?w=800',
    1, 'UPCOMING', 1
);

INSERT INTO EVENTS (
    EVENT_ID, TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
    EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
    MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
    IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
) VALUES (
    3,
    'Strategic Leadership and Agile Management',
    'Executive summit focusing on engineering leadership, modern agile delivery frameworks (Scrum and Kanban), and high-stakes organizational decision making.',
    3, 2, 3,
    TO_DATE('2026-12-18', 'YYYY-MM-DD'), '11:00 AM', '04:00 PM', 'Amman - Abdali Boulevard',
    60.00, 40, 2,
    'Recommended for team leads, project managers, and tech entrepreneurs.',
    'https://images.unsplash.com/photo-1515187029135-18ee286d815b?w=800',
    0, 'UPCOMING', 1
);

INSERT INTO EVENTS (
    EVENT_ID, TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
    EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
    MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
    IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
) VALUES (
    4,
    'Cloud Architecture and Resilient Microservices',
    'Advanced engineering track exploring distributed microservices architecture, fault-tolerant cloud design, and production Kubernetes deployments.',
    1, 3, 2,
    TO_DATE('2026-12-22', 'YYYY-MM-DD'), '09:30 AM', '03:30 PM', 'Amman - University Campus',
    45.00, 60, 18,
    'Familiarity with networking concepts, Linux fundamentals, and containerization.',
    'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=800',
    1, 'UPCOMING', 1
);

INSERT INTO EVENTS (
    EVENT_ID, TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
    EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
    MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
    IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
) VALUES (
    5,
    'Modern UI/UX and Design Systems Workshop',
    'Practical workshop on creating scalable design systems, multi-platform UX research, and turning Figma components into production-ready frontend code.',
    2, 4, 1,
    TO_DATE('2026-12-28', 'YYYY-MM-DD'), '10:00 AM', '02:00 PM', 'Amman - King Hussein Business Park',
    20.00, 25, 5,
    'Personal laptop with Figma account and basic web development knowledge.',
    'https://images.unsplash.com/photo-1581291518655-9523c932deda?w=800',
    0, 'UPCOMING', 1
);

INSERT INTO EVENTS (
    EVENT_ID, TITLE, DESCRIPTION, TYPE_ID, CATEGORY_ID, ORGANIZER_ID,
    EVENT_DATE, START_TIME, END_TIME, LOCATION, PRICE,
    MAX_CAPACITY, REMAINING_SEATS, REQUIREMENTS, IMAGE_URL,
    IS_FEATURED, EVENT_STATUS, REGISTRATION_OPEN
) VALUES (
    6,
    'Cybersecurity and Ethical Hacking Bootcamp',
    'Hands-on intensive bootcamp exploring web application security vulnerabilities, penetration testing methodologies, and defensive cyber architecture.',
    2, 1, 2,
    TO_DATE('2026-11-10', 'YYYY-MM-DD'), '09:00 AM', '04:00 PM', 'Amman - Tech Oasis',
    50.00, 35, 0,
    'Basic knowledge of operating systems, HTTP protocols, and networking.',
    'https://images.unsplash.com/photo-1550751827-4bd374c3f58b?w=800',
    0, 'COMPLETED', 0
);

-- خطوة 10: تعبئة جدول الحجوزات (REGISTRATIONS)
INSERT INTO REGISTRATIONS (
    REGISTRATION_ID, REFERENCE_NUMBER, EVENT_ID, USER_ID,
    REGISTRATION_DATE, STATUS, FEE_AMOUNT
) VALUES (
    1, 'BK-20261010-9A4F2', 1, 2,
    TO_TIMESTAMP('2026-10-10 10:15:00', 'YYYY-MM-DD HH24:MI:SS'), 'CONFIRMED', 25.00
);

INSERT INTO REGISTRATIONS (
    REGISTRATION_ID, REFERENCE_NUMBER, EVENT_ID, USER_ID,
    REGISTRATION_DATE, STATUS, FEE_AMOUNT
) VALUES (
    2, 'BK-20261012-7B3K8', 2, 2,
    TO_TIMESTAMP('2026-10-12 11:30:00', 'YYYY-MM-DD HH24:MI:SS'), 'CONFIRMED', 0.00
);

INSERT INTO REGISTRATIONS (
    REGISTRATION_ID, REFERENCE_NUMBER, EVENT_ID, USER_ID,
    REGISTRATION_DATE, STATUS, FEE_AMOUNT
) VALUES (
    3, 'BK-20261014-4C2X9', 3, 3,
    TO_TIMESTAMP('2026-10-14 14:20:00', 'YYYY-MM-DD HH24:MI:SS'), 'CONFIRMED', 60.00
);

INSERT INTO REGISTRATIONS (
    REGISTRATION_ID, REFERENCE_NUMBER, EVENT_ID, USER_ID,
    REGISTRATION_DATE, STATUS, FEE_AMOUNT
) VALUES (
    4, 'BK-20261016-1D8M5', 4, 4,
    TO_TIMESTAMP('2026-10-16 09:45:00', 'YYYY-MM-DD HH24:MI:SS'), 'CONFIRMED', 45.00
);

INSERT INTO REGISTRATIONS (
    REGISTRATION_ID, REFERENCE_NUMBER, EVENT_ID, USER_ID,
    REGISTRATION_DATE, STATUS, FEE_AMOUNT
) VALUES (
    5, 'BK-20261018-0E7L3', 5, 5,
    TO_TIMESTAMP('2026-10-18 16:10:00', 'YYYY-MM-DD HH24:MI:SS'), 'CANCELLED', 20.00
);

-- خطوة 11: إعادة تفعيل الـ Triggers بعد اكتمال التعبئة
BEGIN
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_SYNC_EVENT_CAPACITY ENABLE';
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_BEFORE_REGISTRATION ENABLE';
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_UPDATE_REMAINING_SEATS ENABLE';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

-- خطوة 12: تثبيت كافة البيانات نهائياً
COMMIT;

SELECT 'SUCCESS: All 6 Events, Categories, Users, and Registrations have been committed successfully!' AS RESULT FROM DUAL;
