-- =============================================================
-- BASE DE DATOS: App médica para citas en línea
-- =============================================================
DROP DATABASE IF EXISTS clinica_online;
CREATE DATABASE clinica_online;
USE clinica_online;

-- =============================================================
-- 1) TABLAS
-- =============================================================

-- Tabla de especialidades médicas
CREATE TABLE especialidades (
    id_especialidad INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion VARCHAR(255)
);

-- Tabla de médicos
CREATE TABLE medicos (
    id_medico INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellidos VARCHAR(150) NOT NULL,
    telefono VARCHAR(15),
    email VARCHAR(120) UNIQUE,
    fecha_contratacion DATE
);

-- Relación muchos a muchos: médico - especialidad
CREATE TABLE medico_especialidad (
    id_medico INT,
    id_especialidad INT,
    PRIMARY KEY (id_medico, id_especialidad),
    FOREIGN KEY (id_medico) REFERENCES medicos(id_medico) ON DELETE CASCADE,
    FOREIGN KEY (id_especialidad) REFERENCES especialidades(id_especialidad) ON DELETE CASCADE
);

-- Tabla de pacientes
CREATE TABLE pacientes (
    id_paciente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellidos VARCHAR(150) NOT NULL,
    telefono VARCHAR(15),
    email VARCHAR(120) UNIQUE,
    fecha_nacimiento DATE
);

-- Tabla de consultorios
CREATE TABLE consultorios (
    id_consultorio INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    ubicacion VARCHAR(150)
);

-- Tabla de usuarios (para login: pacientes, médicos y admin)
CREATE TABLE usuarios (
    id_usuario INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    rol ENUM('paciente','medico','admin') NOT NULL,
    id_paciente INT NULL,
    id_medico INT NULL,
    FOREIGN KEY (id_paciente) REFERENCES pacientes(id_paciente) ON DELETE CASCADE,
    FOREIGN KEY (id_medico) REFERENCES medicos(id_medico) ON DELETE CASCADE
);

-- Tabla de citas
CREATE TABLE citas (
    id_cita INT AUTO_INCREMENT PRIMARY KEY,
    id_paciente INT NOT NULL,
    id_medico INT NOT NULL,
    id_consultorio INT NOT NULL,
    fecha_cita DATE NOT NULL,
    hora_cita TIME NOT NULL,
    estado ENUM('pendiente','confirmada','cancelada') DEFAULT 'pendiente',
    notas VARCHAR(255),
    FOREIGN KEY (id_paciente) REFERENCES pacientes(id_paciente),
    FOREIGN KEY (id_medico) REFERENCES medicos(id_medico),
    FOREIGN KEY (id_consultorio) REFERENCES consultorios(id_consultorio)
);

-- =============================================================
-- 2) DATOS DE EJEMPLO
-- =============================================================

INSERT INTO especialidades (nombre, descripcion) VALUES
('Cardiología','Tratamiento de enfermedades del corazón'),
('Dermatología','Tratamiento de la piel'),
('Pediatría','Atención médica a niños'),
('Neurología','Sistema nervioso y cerebro'),
('Ginecología','Salud reproductiva femenina'),
('Odontología','Salud dental');

INSERT INTO medicos (nombre, apellidos, telefono, email, fecha_contratacion) VALUES
('Juan','Pérez Gómez','5551112222','juan.perez@clinica.com','2020-01-15'),
('María','López Ruiz','5553334444','maria.lopez@clinica.com','2019-03-22'),
('Carlos','Ramírez Soto','5555556666','carlos.ramirez@clinica.com','2021-06-10'),
('Ana','Martínez Vega','5557778888','ana.martinez@clinica.com','2018-11-01'),
('Pedro','Hernández Díaz','5559990000','pedro.hernandez@clinica.com','2022-02-05');

INSERT INTO medico_especialidad VALUES
(1,1),(2,2),(3,3),(4,4),(5,5),(5,6);

INSERT INTO pacientes (nombre, apellidos, telefono, email, fecha_nacimiento) VALUES
('Luis','Torres Gómez','5511112233','luis.torres@gmail.com','1990-05-10'),
('Elena','Ramírez Díaz','5522223344','elena.ramirez@gmail.com','1985-09-20'),
('Jorge','Fernández Ruiz','5533334455','jorge.fernandez@gmail.com','2000-01-15'),
('Paola','Sánchez López','5544445566','paola.sanchez@gmail.com','1995-12-30'),
('Andrés','Morales Pérez','5555556677','andres.morales@gmail.com','1988-07-08');

INSERT INTO consultorios (nombre, ubicacion) VALUES
('Consultorio 1','Piso 1 - Ala A'),
('Consultorio 2','Piso 1 - Ala B'),
('Consultorio 3','Piso 2 - Ala C'),
('Consultorio 4','Piso 2 - Ala D'),
('Consultorio 5','Piso 3 - Ala E');

INSERT INTO usuarios (username,password,rol,id_paciente,id_medico) VALUES
('luis.t','1234','paciente',1,NULL),
('elena.r','1234','paciente',2,NULL),
('jorge.f','1234','paciente',3,NULL),
('paola.s','1234','paciente',4,NULL),
('andres.m','1234','paciente',5,NULL),
('juan.p','1234','medico',NULL,1),
('maria.l','1234','medico',NULL,2),
('carlos.r','1234','medico',NULL,3),
('ana.m','1234','medico',NULL,4),
('pedro.h','1234','medico',NULL,5),
('admin','admin','admin',NULL,NULL);

INSERT INTO citas (id_paciente,id_medico,id_consultorio,fecha_cita,hora_cita,estado,notas) VALUES
(1,1,1,'2023-08-20','10:00:00','confirmada','Chequeo general'),
(2,2,2,'2023-08-21','11:00:00','pendiente','Consulta dermatológica'),
(3,3,3,'2023-08-22','09:30:00','confirmada','Revisión pediátrica'),
(4,4,4,'2023-08-23','12:00:00','cancelada','Estudio neurológico'),
(5,5,5,'2023-08-24','14:00:00','pendiente','Control de embarazo');

-- =============================================================
-- 3) FUNCIONES, PROCEDIMIENTOS Y TRIGGERS
-- =============================================================

DROP FUNCTION IF EXISTS fn_calcular_edad;
DROP PROCEDURE IF EXISTS sp_ping;
DROP PROCEDURE IF EXISTS sp_agendar_cita;
DROP TRIGGER IF EXISTS trg_citas_no_solapadas;

DELIMITER $$

-- Función para calcular edad a partir de fecha de nacimiento
CREATE FUNCTION fn_calcular_edad(p_fecha_nac DATE)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE edad INT;
    IF p_fecha_nac IS NULL THEN
        RETURN NULL;
    END IF;
    SET edad = TIMESTAMPDIFF(YEAR, p_fecha_nac, CURDATE());
    RETURN edad;
END $$

-- Procedimiento simple para verificar conexión
CREATE PROCEDURE sp_ping()
BEGIN
    SELECT 'OK' AS status, NOW() AS server_time;
END $$

-- Procedimiento seguro para agendar cita (valida conflictos)
CREATE PROCEDURE sp_agendar_cita(
    IN  p_id_paciente INT,
    IN  p_id_medico INT,
    IN  p_id_consultorio INT,
    IN  p_fecha DATE,
    IN  p_hora TIME,
    IN  p_notas VARCHAR(255),
    OUT p_id_cita INT
)
BEGIN
    DECLARE v_conflictos INT DEFAULT 0;

    SELECT COUNT(*) INTO v_conflictos
    FROM citas
    WHERE fecha_cita = p_fecha
      AND hora_cita  = p_hora
      AND (id_medico = p_id_medico OR id_consultorio = p_id_consultorio)
      AND estado <> 'cancelada';

    IF v_conflictos > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Conflicto: médico o consultorio no disponibles en ese horario';
    END IF;

    INSERT INTO citas(id_paciente,id_medico,id_consultorio,fecha_cita,hora_cita,estado,notas)
    VALUES(p_id_paciente,p_id_medico,p_id_consultorio,p_fecha,p_hora,'pendiente',p_notas);

    SET p_id_cita = LAST_INSERT_ID();
END $$

-- Trigger para evitar doble booking
CREATE TRIGGER trg_citas_no_solapadas
BEFORE INSERT ON citas
FOR EACH ROW
BEGIN
    DECLARE v_cnt INT;

    -- Evitar doble booking por médico
    SELECT COUNT(*) INTO v_cnt
    FROM citas
    WHERE id_medico = NEW.id_medico
      AND fecha_cita = NEW.fecha_cita
      AND hora_cita = NEW.hora_cita
      AND estado <> 'cancelada';
    IF v_cnt > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El médico ya tiene una cita en ese horario';
    END IF;

    -- Evitar doble booking por consultorio
    SELECT COUNT(*) INTO v_cnt
    FROM citas
    WHERE id_consultorio = NEW.id_consultorio
      AND fecha_cita = NEW.fecha_cita
      AND hora_cita = NEW.hora_cita
      AND estado <> 'cancelada';
    IF v_cnt > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El consultorio ya está ocupado en ese horario';
    END IF;
END $$
DELIMITER ;

-- =============================================================
-- PRUEBAS
-- =============================================================
-- CALL sp_ping();
-- SELECT nombre, fn_calcular_edad(fecha_nacimiento) AS edad FROM pacientes;
-- CALL sp_agendar_cita(1,2,2,'2023-09-01','10:00:00','Nueva cita',@id_nueva);
-- SELECT @id_nueva AS nueva_cita_id;
