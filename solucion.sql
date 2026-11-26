USE employees_db;

DELIMITER //
CREATE OR REPLACE FUNCTION f_num_subordinates(
	p_employee_id INT 
)RETURNS INT
READS SQL DATA  
BEGIN 
	DECLARE v_sub INT;
	SELECT COUNT(*) INTO v_sub
	FROM employees e
	WHERE e.boss_id=p_employee_id; 
	RETURN v_sub;
END //
DELIMITER ;
		


DELIMITER //
CREATE OR REPLACE PROCEDURE p_end_contract(
	p_employee_id INT,
	p_end_date DATE 
)
BEGIN 
	DECLARE v_fecha_fin DATE ;
	DECLARE v_boss_id INT;
	SET v_sub_num= f_num_subordinates(p_employee_id);
	SELECT end_date INTO v_fecha_fin
	FROM employeees
	WHERE employee_id=p_employee_id;
	
	IF v_fecha_fin IS NULL THEN 
		IF v_sub_num!=0 THEN
			IF v_boss_id IS NOT NULL THEN
				UPDATE employees 
				SET boss_id=v_boss_id 
				WHERE boss_id=p_employee_id;
			END IF ;
			IF v_boss_id IS NULL THEN 
				SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT='No hay jefe al que transferir los subordinados';
			END IF;
		END IF;
		UPDATE employees
		SET end_date=v_fecha_fin
		WHERE employee_id=p_employee_id;
	END IF;
	IF v_fecha_fin IS NOT NULL THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT='Ya existe una fecha fin';
	END IF;
END//
DELIMITER ;


DELIMITER //
CREATE OR REPLACE PROCEDURE p_end_contract_tx(
	p_employee_id INT,
	p_end_date DATE 
)
BEGIN 
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN 
		ROLLBACK;
		RESIGNAL;
	END;
	
	START TRANSACTION;
	CALL p_end_contract(p_employee_id,p_end_date);
	
	COMMIT ;
END //
DELIMITER ;
	
-- TEST EJ 1 ======================================================
CALL p_populate();

SELECT f_num_subordinates(1);
CALL p_end_contract_tx(1,'2026-12-31');

SELECT * FROM employees;
SELECT f_num_subordinates(1);

CALL p_end_contract_tx(4,'2026-12-31');
CALL p_end_contract_tx(99,'2026-12-31');
	





-- EJ 2=============================================

DELIMITER //
CREATE OR REPLACE FUNCTION f_seniority(
	p_employee_id INT 
)RETURNS INT 
BEGIN 
	DECLARE v_fecha_hoy DATE ;
	DECLARE v_date INT ;
	DECLARE v_year INT ;
	DECLARE v_fecha_inicio;
	SET CURDATE() INTO v_fecha_hoy;
	SELECT start_date from employees
	WHERE employee_id=p_employee_id ;
-- HE TENIDO QUE BUSCAR UNA FUNCION PARA RESTAR LAS FECHAS EN INTERNET
	SELECT DATEDIFF(v_fecha_hoy, v_fecha_inicio) INTO v_date;
	SELECT YEAR(v_date) INTO v_year;
	RETURN v_year;
	
END//
DELIMITER ;


DELIMITER //
CREATE OR REPLACE PROCEDURE p_raise_department_salaries(
	p_department_id INT,
	p_percentage DOUBLE  
)RETURNS INT 
BEGIN 
	IF p_percentage <= 0 OR p_percentage>0.1 THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT='El porcentaje es menor que 0 o mayor que 10';
	END IF;
	IF NOT EXISTS(
		SELECT * 
		FROM departments
		WHERE department_id=p_department_id;
	) THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT='No existe ese departamento';
	END IF;
END//
DELIMITER ;