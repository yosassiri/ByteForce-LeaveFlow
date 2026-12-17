-- LeaveFlow | USERS | Oracle 21c | 1 of 4
-- Prerequisites: None. Use only in a fresh target schema.
-- Oracle automatically indexes the primary and unique keys.

create table users (
  user_id INTEGER generated always as identity constraint nn_users_user_id not null,
  username VARCHAR2(50) constraint nn_users_username not null,
  password_hash VARCHAR2(255) constraint nn_users_password_hash not null,
  role VARCHAR2(20) constraint nn_users_role not null
);

alter table users add constraint pk_users_user_id primary key (user_id);

alter table users add constraint uq_users_username unique (username);

alter table users add constraint ck_users_role check (role in ('Employee','Manager','Admin'));
