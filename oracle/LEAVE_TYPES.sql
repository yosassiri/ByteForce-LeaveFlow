-- LeaveFlow | LEAVE_TYPES | Oracle 21c | 3 of 4
-- Prerequisites: None. Use only in a fresh target schema.
-- Oracle automatically indexes the primary and unique keys.

create table leave_types (
  leave_type_id INTEGER generated always as identity constraint nn_lt_leave_type_id not null,
  type_name VARCHAR2(50) constraint nn_lt_type_name not null,
  annual_allowance NUMBER(5,1) constraint nn_lt_annual_allowance not null,
  description VARCHAR2(255)
);

alter table leave_types add constraint pk_lt_leave_type_id primary key (leave_type_id);

alter table leave_types add constraint uq_lt_type_name unique (type_name);

alter table leave_types add constraint ck_lt_annual_allowance check (annual_allowance >= 0);
