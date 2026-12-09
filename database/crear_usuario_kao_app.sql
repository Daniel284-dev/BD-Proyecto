-- =====================================================================
-- KAO Fidelización — usuario de la aplicación
-- Ejecutar como root en MySQL Workbench DESPUÉS de kao_backend_completo.sql.
-- La API se conecta con este usuario (nunca con root): solo puede leer,
-- insertar, actualizar, borrar filas y ejecutar los procedimientos.
-- No puede crear ni borrar tablas (prueba SQL-10: DROP TABLE → permiso denegado).
-- Cambia 'KaoApp2026!' por la contraseña que quieras y ponla en api/.env.
-- =====================================================================
DROP USER IF EXISTS 'kao_app'@'localhost';
CREATE USER 'kao_app'@'localhost' IDENTIFIED BY 'KaoApp2026!';
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON mydb.* TO 'kao_app'@'localhost';
FLUSH PRIVILEGES;

-- Comprobación
SHOW GRANTS FOR 'kao_app'@'localhost';
