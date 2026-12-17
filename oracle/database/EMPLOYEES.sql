-- LeaveFlow | EMPLOYEES | Oracle 21c | 2 of 4
-- Prerequisites: USERS. Use only in a fresh target schema.
-- Oracle automatically indexes the primary and unique keys.

create table employees (
  employee_id INTEGER generated always as identity constraint nn_emp_employee_id not null,
  user_id INTEGER constraint nn_emp_user_id not null,
  full_name VARCHAR2(100) constraint nn_emp_full_name not null,
  department VARCHAR2(50),
  job_title VARCHAR2(50),
  manager_id INTEGER,
  leave_balance NUMBER(5,1) default 0 constraint nn_emp_leave_balance not null
);

alter table employees add constraint pk_emp_employee_id primary key (employee_id);

alter table employees add constraint uq_emp_user_id unique (user_id);

alter table employees add constraint fk_emp_user_id foreign key (user_id) references users(user_id);

alter table employees add constraint fk_emp_manager_id foreign key (manager_id) references employees(employee_id);

alter table employees add constraint ck_emp_manager_id check (manager_id <> employee_id);

alter table employees add constraint ck_emp_leave_balance check (leave_balance >= 0);

create index ix_emp_manager on employees(manager_id);
