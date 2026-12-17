CREATE OR REPLACE PACKAGE CATEGORIES_PKG
AS
  PROCEDURE Get_All_CATEGORIES;
  PROCEDURE Get_CATEGORIES_By_Id(cat_id IN NUMBER);
  PROCEDURE Get_Popular_Categories;
  PROCEDURE Create_CATEGORIES(
        p_name         IN CATEGORIES.name%TYPE,
        p_IS_POPULAR   IN CATEGORIES.IS_POPULAR%TYPE,
        p_description  IN VARCHAR2 DEFAULT NULL,
        p_image_url    IN VARCHAR2 DEFAULT NULL
    );
  PROCEDURE Update_CATEGORIES(
        p_id           IN NUMBER,
        p_name         IN CATEGORIES.name%TYPE,
        p_IS_POPULAR   IN CATEGORIES.IS_POPULAR%TYPE,
        p_description  IN VARCHAR2 DEFAULT NULL,
        p_image_url    IN VARCHAR2 DEFAULT NULL
    ); 
  PROCEDURE Delete_CATEGORIES(p_id IN NUMBER);

END CATEGORIES_PKG;
/

CREATE OR REPLACE PACKAGE BODY CATEGORIES_PKG AS

    PROCEDURE Get_All_CATEGORIES AS
        c_all SYS_REFCURSOR;
    BEGIN 
        OPEN c_all FOR SELECT * FROM CATEGORIES;
        DBMS_SQL.RETURN_RESULT(c_all);
    END Get_All_CATEGORIES;

    PROCEDURE Get_CATEGORIES_By_Id(cat_id IN NUMBER) AS
        c_all SYS_REFCURSOR;
    BEGIN
        OPEN c_all FOR SELECT * FROM CATEGORIES WHERE CATEGORIES.category_id = cat_id;
        DBMS_SQL.RETURN_RESULT(c_all);
    END Get_CATEGORIES_By_Id;
    
    PROCEDURE Get_Popular_Categories
    AS
        c_all SYS_REFCURSOR;
    BEGIN
        OPEN c_all FOR SELECT * FROM categories WHERE is_popular=1;
        DBMS_SQL.RETURN_RESULT(c_all);
    END Get_Popular_Categories;

    PROCEDURE Create_CATEGORIES(
        p_name         IN CATEGORIES.name%TYPE,
        p_IS_POPULAR   IN CATEGORIES.IS_POPULAR%TYPE,
        p_description  IN VARCHAR2 DEFAULT NULL,
        p_image_url    IN VARCHAR2 DEFAULT NULL
    ) AS
    BEGIN
        INSERT INTO CATEGORIES (NAME, IS_POPULAR, DESCRIPTION, IMAGE_URL)
        VALUES (p_name, p_IS_POPULAR, p_description, p_image_url);
        COMMIT;
    END Create_CATEGORIES;

    PROCEDURE Update_CATEGORIES(
        p_id           IN NUMBER,
        p_name         IN CATEGORIES.name%TYPE,
        p_IS_POPULAR   IN CATEGORIES.IS_POPULAR%TYPE,
        p_description  IN VARCHAR2 DEFAULT NULL,
        p_image_url    IN VARCHAR2 DEFAULT NULL
    ) AS
    BEGIN
        UPDATE CATEGORIES 
        SET NAME        = p_name,
            IS_POPULAR  = p_IS_POPULAR,
            DESCRIPTION = NVL(p_description, DESCRIPTION),
            IMAGE_URL   = NVL(p_image_url, IMAGE_URL)
        WHERE category_id = p_id;
        COMMIT;
    END Update_CATEGORIES;

    PROCEDURE Delete_CATEGORIES(p_id IN NUMBER) AS
    BEGIN
        DELETE FROM CATEGORIES WHERE CATEGORIES.category_id = p_id;
        COMMIT;
    END Delete_CATEGORIES;

END CATEGORIES_PKG;
/
