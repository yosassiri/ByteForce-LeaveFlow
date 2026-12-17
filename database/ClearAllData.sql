-- =====================================================================
-- CLEAR ALL DATA SCRIPT (EVENTORA DATABASE)
-- سكريبت حذف جميع البيانات من كافة الجداول بالترتيب الصحيح للاعتماديات
-- نفّذ هذا الكود في Oracle SQL Developer لتفريغ الجداول قبل تنفيذ SeedData.sql
-- =====================================================================

-- 1. حذف بيانات الحجوزات أولاً (مرتبطة بـ EVENTS و USERS)
DELETE FROM REGISTRATIONS;

-- 2. حذف بيانات الفعاليات (مرتبطة بـ CATEGORIES و ORGANIZERS و EVENT_TYPES)
DELETE FROM EVENTS;

-- 3. حذف بيانات المستخدمين (مرتبطة بـ ROLES)
DELETE FROM USERS;

-- 4. حذف بيانات الجداول المرجعية والمنظمين والتصنيفات
DELETE FROM ORGANIZERS;
DELETE FROM CATEGORIES;
DELETE FROM EVENT_TYPES;
DELETE FROM ROLES;

-- 5. تثبيت التغييرات نهائياً
COMMIT;

-- رسالة تأكيد النجاح
SELECT 'All tables cleared successfully. You can now run SeedData.sql!' AS STATUS FROM DUAL;
