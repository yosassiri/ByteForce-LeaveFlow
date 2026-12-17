-- LeaveFlow | LEAVE_REQUESTS | Oracle 21c | 4 of 4
-- Prerequisites: EMPLOYEES and LEAVE_TYPES. Use only in a fresh target schema.
-- Oracle automatically indexes the primary and unique keys.

create table leave_requests (
  request_id INTEGER generated always as identity constraint nn_req_request_id not null,
  employee_id INTEGER constraint nn_req_employee_id not null,
  leave_type_id INTEGER constraint nn_req_leave_type_id not null,
  start_date DATE constraint nn_req_start_date not null,
  end_date DATE constraint nn_req_end_date not null,
  total_days NUMBER(4,1) constraint nn_req_total_days not null,
  reason VARCHAR2(255) constraint nn_req_reason not null,
  status VARCHAR2(10) default 'Pending' constraint nn_req_status not null,
  reviewed_by INTEGER,
  decision_date DATE
);

alter table leave_requests add constraint pk_req_request_id primary key (request_id);

alter table leave_requests add constraint fk_req_employee_id foreign key (employee_id) references employees(employee_id);

alter table leave_requests add constraint fk_req_leave_type_id foreign key (leave_type_id) references leave_types(leave_type_id);

alter table leave_requests add constraint ck_req_end_date check (end_date >= start_date);

alter table leave_requests add constraint ck_req_total_days check (total_days > 0);

alter table leave_requests add constraint ck_req_status check (status in ('Pending','Approved','Rejected'));

alter table leave_requests add constraint fk_req_reviewed_by foreign key (reviewed_by) references employees(employee_id);

alter table leave_requests add constraint ck_request_decision check (
 (status='Pending' and reviewed_by is null and decision_date is null) or
 (status in ('Approved','Rejected') and reviewed_by is not null and decision_date is not null));

create index ix_req_emp_date on leave_requests(employee_id,start_date);

create index ix_req_type_date on leave_requests(leave_type_id,start_date);

create index ix_req_reviewer on leave_requests(reviewed_by);

create index ix_req_status_date on leave_requests(status,start_date);
