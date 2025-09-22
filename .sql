-- clinic_db.sql
-- Clinic Booking System
-- Creates database, tables, constraints and relationships for a clinic booking system

-- 1) Create database and select it
CREATE DATABASE IF NOT EXISTS clinic_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE clinic_db;

-- 2) Supporting lookup tables
CREATE TABLE IF NOT EXISTS Specialties (
    specialty_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Clinics (
    clinic_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    address VARCHAR(300),
    phone VARCHAR(30),
    email VARCHAR(150),
    UNIQUE (name, address)
) ENGINE=InnoDB;

-- 3) Core user/people tables
CREATE TABLE IF NOT EXISTS Doctors (
    doctor_id INT AUTO_INCREMENT PRIMARY KEY,
    clinic_id INT NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE,
    phone VARCHAR(30),
    license_number VARCHAR(50) UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_doctor_clinic FOREIGN KEY (clinic_id) REFERENCES Clinics(clinic_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Patients (
    patient_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    date_of_birth DATE,
    gender ENUM('Male','Female','Other') DEFAULT 'Other',
    phone VARCHAR(30),
    email VARCHAR(150),
    national_id VARCHAR(100) UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 4) Many-to-Many: Doctors <-> Specialties
CREATE TABLE IF NOT EXISTS DoctorSpecialties (
    doctor_id INT NOT NULL,
    specialty_id INT NOT NULL,
    PRIMARY KEY (doctor_id, specialty_id),
    CONSTRAINT fk_ds_doctor FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ds_specialty FOREIGN KEY (specialty_id) REFERENCES Specialties(specialty_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 5) Appointments (one patient can have many appointments; one doctor many appointments)
CREATE TABLE IF NOT EXISTS Appointments (
    appointment_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    clinic_id INT NOT NULL,
    appointment_datetime DATETIME NOT NULL,
    duration_minutes INT DEFAULT 30,
    status ENUM('Scheduled','Completed','Cancelled','No-Show') DEFAULT 'Scheduled',
    reason VARCHAR(500),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_appt_patient FOREIGN KEY (patient_id) REFERENCES Patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_appt_doctor FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_appt_clinic FOREIGN KEY (clinic_id) REFERENCES Clinics(clinic_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    -- prevent double-booking for same doctor at same datetime (simple constraint - may require app-level checks for overlapping ranges)
    UNIQUE (doctor_id, appointment_datetime)
) ENGINE=InnoDB;

-- 6) Treatments / Services catalog
CREATE TABLE IF NOT EXISTS Services (
    service_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    duration_minutes INT NOT NULL DEFAULT 30,
    price DECIMAL(10,2) DEFAULT 0.00
) ENGINE=InnoDB;

-- 7) AppointmentServices (many-to-many: an appointment can include multiple services)
CREATE TABLE IF NOT EXISTS AppointmentServices (
    appointment_id INT NOT NULL,
    service_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    PRIMARY KEY (appointment_id, service_id),
    CONSTRAINT fk_as_appointment FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_as_service FOREIGN KEY (service_id) REFERENCES Services(service_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 8) Medical records (one-to-many: patient -> records). Each record references an appointment optionally.
CREATE TABLE IF NOT EXISTS MedicalRecords (
    record_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    appointment_id INT, -- nullable: notes may be added outside an appointment
    record_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    notes TEXT,
    diagnosis VARCHAR(255),
    created_by_doctor_id INT,
    CONSTRAINT fk_mr_patient FOREIGN KEY (patient_id) REFERENCES Patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_mr_appt FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_mr_doctor FOREIGN KEY (created_by_doctor_id) REFERENCES Doctors(doctor_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 9) Prescriptions (one-to-many connected to medical records)
CREATE TABLE IF NOT EXISTS Prescriptions (
    prescription_id INT AUTO_INCREMENT PRIMARY KEY,
    record_id INT NOT NULL,
    prescribed_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    medication VARCHAR(255) NOT NULL,
    dosage VARCHAR(255),
    frequency VARCHAR(255),
    duration VARCHAR(100),
    notes TEXT,
    CONSTRAINT fk_pres_record FOREIGN KEY (record_id) REFERENCES MedicalRecords(record_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 10) Users table for staff / admins (example of one-to-one profile to doctor if needed)
CREATE TABLE IF NOT EXISTS Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(150) UNIQUE,
    role ENUM('Admin','Reception','Doctor','Nurse','Pharmacist') NOT NULL DEFAULT 'Reception',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Optional: link user to doctor (one-to-one where applicable)
CREATE TABLE IF NOT EXISTS DoctorAccounts (
    doctor_id INT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    CONSTRAINT fk_da_doctor FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_da_user FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 11) Indexes to improve common queries
CREATE INDEX idx_appointments_patient ON Appointments(patient_id);
CREATE INDEX idx_appointments_doctor ON Appointments(doctor_id);
CREATE INDEX idx_medicalrecords_patient ON MedicalRecords(patient_id);

-- 12) Sample data (optional). COMMENT OUT if you don't want initial seed data.
INSERT INTO Clinics (name, address, phone, email)
VALUES ('Downtown Health Center', '123 Main St, City', '020-1234567', 'info@downtownclinic.example');

INSERT INTO Specialties (name, description)
VALUES ('General Practice', 'General family medicine'),
       ('Pediatrics', 'Child health'),
       ('Dermatology', 'Skin specialist');

INSERT INTO Doctors (clinic_id, first_name, last_name, email, phone, license_number)
VALUES (1, 'Alice', 'Mwangi', 'alice.mwangi@example.com', '0711000001', 'LIC-DR-001'),
       (1, 'Samuel', 'Otieno', 'samuel.otieno@example.com', '0711000002', 'LIC-DR-002');

INSERT INTO DoctorSpecialties (doctor_id, specialty_id) VALUES
(1, 1), (1, 3), -- Dr Alice: GP, Dermatology
(2, 1), (2, 2); -- Dr Samuel: GP, Pediatrics

INSERT INTO Patients (first_name, last_name, date_of_birth, gender, phone, email, national_id)
VALUES ('John', 'Doe', '1985-02-20', 'Male', '0712000001', 'john.doe@example.com', 'ID123456'),
       ('Jane', 'Wanjiru', '1990-08-15', 'Female', '0712000002', 'jane.w@example.com', 'ID123457');

INSERT INTO Services (name, description, duration_minutes, price)
VALUES ('Consultation', 'General consultation', 30, 20.00),
       ('Blood Test', 'Basic blood panel', 15, 10.00),
       ('X-Ray', 'Chest X-Ray', 20, 40.00);

-- Example appointment
INSERT INTO Appointments (patient_id, doctor_id, clinic_id, appointment_datetime, duration_minutes, status, reason)
VALUES (1, 1, 1, '2025-10-01 09:00:00', 30, 'Scheduled', 'Routine check up');

INSERT INTO AppointmentServices (appointment_id, service_id, quantity) VALUES (1, 1, 1);


