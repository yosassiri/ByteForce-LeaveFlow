set sqlblanklines on
CREATE OR REPLACE PACKAGE LEAVEFLOW_PKG authid definer as
  procedure submit_leave_request(
      p_employee number,
      p_type number,
      p_start date,
      p_end date,
      p_days number,
      p_reason varchar2,
      p_request out number
  );

  procedure approve_leave_request(
      p_request number,
      p_manager number
  );

  procedure reject_leave_request(
      p_request number,
      p_manager number
  );

  procedure update_leave_balance(
      p_admin_user number,
      p_employee number,
      p_balance number
  );

  function get_employee_balance(
      p_employee number
  ) return number;

end;
/

CREATE OR REPLACE PACKAGE BODY LEAVEFLOW_PKG as
  function get_employee_balance(
      p_employee number
  ) return number is
    b number;
  begin
    select leave_balance into b from employees where employee_id = p_employee;
    return b;
  exception
    when no_data_found then
      raise_application_error(-20001, 'Employee not found');
  end;

  procedure submit_leave_request(
      p_employee number,
      p_type number,
      p_start date,
      p_end date,
      p_days number,
      p_reason varchar2,
      p_request out number
  ) is
    b number;
    n number;
  begin
    if p_start is null or p_end is null or p_end < p_start then
      raise_application_error(-20002, 'Invalid date range');
    end if;
    if p_days is null or p_days <= 0 or p_days > 999.9 or round(p_days, 1) <> p_days then
      raise_application_error(-20003, 'Days must be 0.1 to 999.9 in tenths');
    end if;
    if trim(p_reason) is null or length(p_reason) > 255 then
      raise_application_error(-20004, 'Reason required, up to 255 characters');
    end if;
    select count(*) into n from leave_types where leave_type_id = p_type;
    if n = 0 then
      raise_application_error(-20005, 'Leave type not found');
    end if;
    b := get_employee_balance(p_employee);
    if b < p_days then
      raise_application_error(-20006, 'Insufficient leave balance');
    end if;
    insert into leave_requests(employee_id, leave_type_id, start_date, end_date, total_days, reason)
      values(p_employee, p_type, p_start, p_end, p_days, p_reason)
      returning request_id into p_request;
  end;

  procedure decide(
      p_request number,
      p_manager number,
      p_status varchar2
  ) is
    r leave_requests%rowtype;
    e employees%rowtype;
    v_role users.role%type;
  begin
    savepoint lf_decision;
    begin
      select * into r from leave_requests where request_id = p_request for update;
    exception
      when no_data_found then
        raise_application_error(-20007, 'Request not found');
    end;
    if r.status <> 'Pending' then
      raise_application_error(-20008, 'Request already decided');
    end if;
    select * into e from employees where employee_id = r.employee_id for update;
    if p_manager is null or e.manager_id is null or e.manager_id <> p_manager then
      raise_application_error(-20009, 'Direct manager required');
    end if;
    select u.role into v_role from users u join employees m on m.user_id = u.user_id
      where m.employee_id = p_manager for update of u.role, m.user_id;
    if v_role <> 'Manager' then
      raise_application_error(-20010, 'Manager role required');
    end if;
    if p_status = 'Approved' then
      update employees set leave_balance = leave_balance - r.total_days
        where employee_id = r.employee_id and leave_balance >= r.total_days;
      if sql%rowcount = 0 then
        raise_application_error(-20006, 'Insufficient leave balance');
      end if;
    end if;
    update leave_requests set status = p_status, reviewed_by = p_manager, decision_date = sysdate
      where request_id = p_request and status = 'Pending';
    if sql%rowcount <> 1 then
      raise_application_error(-20008, 'Request already decided');
    end if;
  exception
    when others then
      rollback to lf_decision;
      raise;
  end;

  procedure approve_leave_request(
      p_request number,
      p_manager number
  ) is
  begin
    decide(p_request, p_manager, 'Approved');
  end;

  procedure reject_leave_request(
      p_request number,
      p_manager number
  ) is
  begin
    decide(p_request, p_manager, 'Rejected');
  end;

  procedure update_leave_balance(
      p_admin_user number,
      p_employee number,
      p_balance number
  ) is
    v_role users.role%type;
  begin
    savepoint lf_adjust;
    begin
      select role into v_role from users where user_id = p_admin_user for update;
    exception
      when no_data_found then
        raise_application_error(-20011, 'Admin required');
    end;
    if v_role <> 'Admin' then
      raise_application_error(-20011, 'Admin required');
    end if;
    if p_balance is null or p_balance < 0 or p_balance > 9999.9 or round(p_balance, 1) <> p_balance then
      raise_application_error(-20012, 'Invalid balance, expected 0 to 9999.9 in tenths');
    end if;
    update employees set leave_balance = p_balance where employee_id = p_employee;
    if sql%rowcount = 0 then
      raise_application_error(-20001, 'Employee not found');
    end if;
  exception
    when others then
      rollback to lf_adjust;
      raise;
  end;
end;
/
