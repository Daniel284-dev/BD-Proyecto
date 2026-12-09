-- #####################################################################
-- KAO Fidelización — BACK-END COMPLETO (MySQL 8.0.16 o superior)
-- CMP 4002 Base de Datos — USFQ
--
-- Contenido, en orden de ejecución:
--   PARTE 1. Modelo físico: tablas, claves y restricciones (CHECK, UNIQUE, FK)
--   PARTE 2. Vistas (5 de reporte + 1 de apoyo)
--   PARTE 3. Stored procedures transaccionales y triggers
--   PARTE 4. Datos de prueba
--
-- Ejecutar completo en MySQL Workbench (ícono del rayo). Borra y recrea
-- el esquema mydb, así que puede ejecutarse varias veces.
-- Contraseña de todos los usuarios de prueba: Kao2026!
-- #####################################################################

-- #################### PARTE 1. MODELO FÍSICO ####################
-- =====================================================================
-- KAO Fidelización — script corregido (mantiene los nombres de Workbench)
-- Requiere MySQL 8.0.16 o superior (por los CHECK)
-- =====================================================================
SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0;
SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0;
SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

DROP SCHEMA IF EXISTS `mydb`;
CREATE SCHEMA `mydb` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `mydb`;

-- ------------------------------------------------------------- diccionarios
CREATE TABLE `rol` (
  `id_rol`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre_rol`      VARCHAR(45)  NOT NULL,
  `descripcion_rol` VARCHAR(150) NULL,
  PRIMARY KEY (`id_rol`),
  UNIQUE INDEX `nombre_rol_UNIQUE` (`nombre_rol`)
) ENGINE = InnoDB;

CREATE TABLE `categoria_producto` (
  `id_categoria_producto` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre_cp`             VARCHAR(45)  NOT NULL,
  `descripcion_cp`        VARCHAR(150) NULL,
  PRIMARY KEY (`id_categoria_producto`),
  UNIQUE INDEX `nombre_cp_UNIQUE` (`nombre_cp`)
) ENGINE = InnoDB;

CREATE TABLE `estado_pedido` (
  `id_estado_pedido` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre_ep`        VARCHAR(45)  NOT NULL,
  PRIMARY KEY (`id_estado_pedido`),
  UNIQUE INDEX `nombre_ep_UNIQUE` (`nombre_ep`)
) ENGINE = InnoDB;

-- ------------------------------------------------------------- principales
CREATE TABLE `usuario` (
  `id_usuario`     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `email_usr`      VARCHAR(150) NOT NULL,
  `password_usr`   CHAR(60)     NOT NULL,                       -- hash bcrypt
  `activo`         TINYINT(1)   NOT NULL DEFAULT 1,
  `fecha_registro` DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `ultimo_acceso`  DATETIME     NULL,
  `rol_id_rol`     INT UNSIGNED NOT NULL,
  PRIMARY KEY (`id_usuario`),
  UNIQUE INDEX `email_usr_UNIQUE` (`email_usr`),
  INDEX `fk_usuario_rol_idx` (`rol_id_rol`),
  CONSTRAINT `fk_usuario_rol` FOREIGN KEY (`rol_id_rol`) REFERENCES `rol` (`id_rol`)
) ENGINE = InnoDB;

CREATE TABLE `plan` (
  `id_plan`              INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  `nombre_plan`          VARCHAR(45)   NOT NULL,
  `puntos_minimos`       INT UNSIGNED  NOT NULL,
  `porcentaje_descuento` DECIMAL(5,2)  NOT NULL,
  `color`                CHAR(7)       NOT NULL,
  PRIMARY KEY (`id_plan`),
  UNIQUE INDEX `nombre_plan_UNIQUE` (`nombre_plan`),
  UNIQUE INDEX `puntos_minimos_UNIQUE` (`puntos_minimos`),
  CONSTRAINT `ck_plan_descuento` CHECK (`porcentaje_descuento` BETWEEN 0 AND 100)
) ENGINE = InnoDB;

CREATE TABLE `beneficio` (
  `id_beneficio`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre_beneficio`      VARCHAR(80)  NOT NULL,
  `descripcion_beneficio` VARCHAR(255) NULL,
  `tipo_beneficio`        VARCHAR(30)  NOT NULL,
  PRIMARY KEY (`id_beneficio`),
  UNIQUE INDEX `nombre_beneficio_UNIQUE` (`nombre_beneficio`)
) ENGINE = InnoDB;

CREATE TABLE `miembro` (
  `id_miembro`         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `cedula_miembro`     CHAR(10)     NOT NULL,
  `nombre_miembro`     VARCHAR(65)  NOT NULL,
  `apellido_miembro`   VARCHAR(65)  NOT NULL,
  `telefono_miembro`   VARCHAR(25)  NULL,
  `fecha_nacimiento`   DATE         NULL,
  `talla`              VARCHAR(15)  NULL,
  `usuario_id_usuario` INT UNSIGNED NOT NULL,
  `plan_id_plan`       INT UNSIGNED NOT NULL,                   -- mantenido por trigger
  PRIMARY KEY (`id_miembro`),
  UNIQUE INDEX `cedula_miembro_UNIQUE` (`cedula_miembro`),
  UNIQUE INDEX `usuario_id_usuario_UNIQUE` (`usuario_id_usuario`), -- garantiza el 1:1
  INDEX `fk_miembro_plan1_idx` (`plan_id_plan`),
  CONSTRAINT `fk_miembro_usuario1` FOREIGN KEY (`usuario_id_usuario`) REFERENCES `usuario` (`id_usuario`),
  CONSTRAINT `fk_miembro_plan1`    FOREIGN KEY (`plan_id_plan`)       REFERENCES `plan` (`id_plan`)
) ENGINE = InnoDB;

CREATE TABLE `evento` (
  `id_evento`          INT UNSIGNED      NOT NULL AUTO_INCREMENT,
  `nombre_evento`      VARCHAR(100)      NOT NULL,
  `descripcion`        VARCHAR(200)      NULL,
  `fecha_evento`       DATETIME          NOT NULL,
  `lugar_evento`       VARCHAR(145)      NOT NULL,
  `cupo_evento`        SMALLINT UNSIGNED NOT NULL,
  `puntos`             INT UNSIGNED      NOT NULL,
  `estado_evento`      ENUM('PROGRAMADO','FINALIZADO','CANCELADO') NOT NULL DEFAULT 'PROGRAMADO',
  `usuario_id_usuario` INT UNSIGNED      NOT NULL,              -- creador (marketing)
  PRIMARY KEY (`id_evento`),
  INDEX `fk_evento_usuario1_idx` (`usuario_id_usuario`),
  CONSTRAINT `fk_evento_usuario1` FOREIGN KEY (`usuario_id_usuario`) REFERENCES `usuario` (`id_usuario`)
) ENGINE = InnoDB;

CREATE TABLE `reto` (
  `id_reto`            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre_reto`        VARCHAR(100) NOT NULL,
  `descripcion_reto`   VARCHAR(255) NULL,
  `fecha_inicio`       DATE         NOT NULL,
  `fecha_fin`          DATE         NOT NULL,
  `meta_reto`          DECIMAL(8,2) NOT NULL,
  `unidad_reto`        VARCHAR(25)  NOT NULL,
  `puntos_reto`        INT UNSIGNED NOT NULL,
  `usuario_id_usuario` INT UNSIGNED NOT NULL,                   -- creador (marketing)
  PRIMARY KEY (`id_reto`),
  INDEX `fk_reto_usuario1_idx` (`usuario_id_usuario`),
  CONSTRAINT `fk_reto_usuario1` FOREIGN KEY (`usuario_id_usuario`) REFERENCES `usuario` (`id_usuario`),
  CONSTRAINT `ck_reto_fechas` CHECK (`fecha_fin` >= `fecha_inicio`),
  CONSTRAINT `ck_reto_meta`   CHECK (`meta_reto` > 0)
) ENGINE = InnoDB;

CREATE TABLE `producto` (
  `id_producto`                             INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  `nombre_producto`                         VARCHAR(100)  NOT NULL,
  `descripcion_producto`                    TEXT          NULL,
  `precio_producto`                         DECIMAL(10,2) NOT NULL,
  `stock_producto`                          INT UNSIGNED  NOT NULL DEFAULT 0, -- nunca negativo
  `estado_producto`                         TINYINT(1)    NOT NULL DEFAULT 1,
  `categoria_producto_id_categoria_producto` INT UNSIGNED NOT NULL,
  PRIMARY KEY (`id_producto`),
  INDEX `fk_producto_categoria_producto1_idx` (`categoria_producto_id_categoria_producto`),
  CONSTRAINT `fk_producto_categoria_producto1` FOREIGN KEY (`categoria_producto_id_categoria_producto`)
    REFERENCES `categoria_producto` (`id_categoria_producto`),
  CONSTRAINT `ck_producto_precio` CHECK (`precio_producto` > 0)
) ENGINE = InnoDB;

CREATE TABLE `pedido` (
  `id_pedido`                      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `fecha_pedido`                   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `porcentaje_descuento`           DECIMAL(5,2) NOT NULL,       -- descuento del plan al comprar
  `miembro_id_miembro`             INT UNSIGNED NOT NULL,
  `estado_pedido_id_estado_pedido` INT UNSIGNED NOT NULL,
  PRIMARY KEY (`id_pedido`),
  INDEX `fk_pedido_miembro1_idx` (`miembro_id_miembro`),
  INDEX `fk_pedido_estado_pedido1_idx` (`estado_pedido_id_estado_pedido`),
  CONSTRAINT `fk_pedido_miembro1` FOREIGN KEY (`miembro_id_miembro`) REFERENCES `miembro` (`id_miembro`),
  CONSTRAINT `fk_pedido_estado_pedido1` FOREIGN KEY (`estado_pedido_id_estado_pedido`)
    REFERENCES `estado_pedido` (`id_estado_pedido`),
  CONSTRAINT `ck_pedido_descuento` CHECK (`porcentaje_descuento` BETWEEN 0 AND 100)
) ENGINE = InnoDB;

CREATE TABLE `movimiento_puntos` (
  `id_movimiento_puntos` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `puntos_mov`           INT UNSIGNED NOT NULL,
  `fecha_mov`            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `descripcion_mov`      VARCHAR(145) NULL,
  `miembro_id_miembro`   INT UNSIGNED NOT NULL,
  `evento_id_evento`     INT UNSIGNED NULL,                     -- origen: evento...
  `reto_id_reto`         INT UNSIGNED NULL,                     -- ...o reto
  PRIMARY KEY (`id_movimiento_puntos`),
  INDEX `fk_movimiento_puntos_miembro1_idx` (`miembro_id_miembro`),
  INDEX `fk_movimiento_puntos_evento1_idx` (`evento_id_evento`),
  INDEX `fk_movimiento_puntos_reto1_idx` (`reto_id_reto`),
  UNIQUE INDEX `uq_mov_evento` (`miembro_id_miembro`, `evento_id_evento`),
  UNIQUE INDEX `uq_mov_reto` (`miembro_id_miembro`, `reto_id_reto`),
  CONSTRAINT `fk_movimiento_puntos_miembro1` FOREIGN KEY (`miembro_id_miembro`) REFERENCES `miembro` (`id_miembro`),
  CONSTRAINT `fk_movimiento_puntos_evento1`  FOREIGN KEY (`evento_id_evento`)   REFERENCES `evento` (`id_evento`),
  CONSTRAINT `fk_movimiento_puntos_reto1`    FOREIGN KEY (`reto_id_reto`)       REFERENCES `reto` (`id_reto`),
  CONSTRAINT `ck_mov_origen` CHECK ((`evento_id_evento` IS NULL) <> (`reto_id_reto` IS NULL))
) ENGINE = InnoDB;

-- ------------------------------------------------------------- intermedias
CREATE TABLE `plan_beneficio` (
  `plan_id_plan`           INT UNSIGNED NOT NULL,
  `beneficio_id_beneficio` INT UNSIGNED NOT NULL,
  `detalle_pb`             VARCHAR(150) NULL,
  PRIMARY KEY (`plan_id_plan`, `beneficio_id_beneficio`),
  INDEX `fk_plan_has_beneficio_beneficio1_idx` (`beneficio_id_beneficio`),
  CONSTRAINT `fk_plan_has_beneficio_plan1` FOREIGN KEY (`plan_id_plan`) REFERENCES `plan` (`id_plan`),
  CONSTRAINT `fk_plan_has_beneficio_beneficio1` FOREIGN KEY (`beneficio_id_beneficio`) REFERENCES `beneficio` (`id_beneficio`)
) ENGINE = InnoDB;

CREATE TABLE `inscripcion_evento` (
  `miembro_id_miembro` INT UNSIGNED NOT NULL,
  `evento_id_evento`   INT UNSIGNED NOT NULL,
  `fecha_inscripcion`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `asistio`            TINYINT(1)   NOT NULL DEFAULT 0,
  PRIMARY KEY (`miembro_id_miembro`, `evento_id_evento`),
  INDEX `fk_miembro_has_evento_evento1_idx` (`evento_id_evento`),
  CONSTRAINT `fk_miembro_has_evento_miembro1` FOREIGN KEY (`miembro_id_miembro`) REFERENCES `miembro` (`id_miembro`),
  CONSTRAINT `fk_miembro_has_evento_evento1`  FOREIGN KEY (`evento_id_evento`)   REFERENCES `evento` (`id_evento`)
) ENGINE = InnoDB;

CREATE TABLE `participacion_reto` (
  `miembro_id_miembro` INT UNSIGNED NOT NULL,
  `reto_id_reto`       INT UNSIGNED NOT NULL,
  `progreso`           DECIMAL(8,2) NOT NULL DEFAULT 0,
  `completado`         TINYINT(1)   NOT NULL DEFAULT 0,
  `fecha_completado`   DATETIME     NULL,
  PRIMARY KEY (`miembro_id_miembro`, `reto_id_reto`),
  INDEX `fk_miembro_has_reto_reto1_idx` (`reto_id_reto`),
  CONSTRAINT `fk_miembro_has_reto_miembro1` FOREIGN KEY (`miembro_id_miembro`) REFERENCES `miembro` (`id_miembro`),
  CONSTRAINT `fk_miembro_has_reto_reto1`    FOREIGN KEY (`reto_id_reto`)       REFERENCES `reto` (`id_reto`),
  CONSTRAINT `ck_progreso` CHECK (`progreso` >= 0)
) ENGINE = InnoDB;

CREATE TABLE `detalle_pedido` (
  `pedido_id_pedido`     INT UNSIGNED      NOT NULL,
  `producto_id_producto` INT UNSIGNED      NOT NULL,
  `cantidad_pedido`      SMALLINT UNSIGNED NOT NULL,
  `precio_unitario`      DECIMAL(10,2)     NOT NULL,            -- precio histórico
  PRIMARY KEY (`pedido_id_pedido`, `producto_id_producto`),
  INDEX `fk_pedido_has_producto_producto1_idx` (`producto_id_producto`),
  CONSTRAINT `fk_pedido_has_producto_pedido1` FOREIGN KEY (`pedido_id_pedido`) REFERENCES `pedido` (`id_pedido`)
    ON DELETE CASCADE,
  CONSTRAINT `fk_pedido_has_producto_producto1` FOREIGN KEY (`producto_id_producto`) REFERENCES `producto` (`id_producto`),
  CONSTRAINT `ck_cantidad` CHECK (`cantidad_pedido` > 0)
) ENGINE = InnoDB;

SET SQL_MODE=@OLD_SQL_MODE;
SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS;
SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS;

-- #################### PARTE 2. VISTAS ####################
-- =====================================================================
-- KAO Fidelización — Vistas
-- Ejecutar después de kao_corregido.sql (esquema mydb)
--   v_pedido_totales          -> vista de apoyo (montos de cada pedido)
--   1. v_ranking_miembros     -> reporte PDF
--   2. v_participacion_eventos-> reporte PDF
--   3. v_retos_completados    -> reporte PDF
--   4. v_ventas_por_plan      -> reporte PDF
--   5. v_productos_mas_vendidos -> reporte PDF
-- =====================================================================
USE `mydb`;

-- ---------------------------------------------------------------------
-- Vista de apoyo: montos de cada pedido.
-- Los montos no se guardan en `pedido` (serían datos derivados y romperían
-- FNBC); se calculan aquí a partir del detalle y del descuento del pedido.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_pedido_totales AS
SELECT pe.id_pedido,
       pe.fecha_pedido,
       pe.miembro_id_miembro,
       ep.nombre_ep                                                     AS estado,
       pe.porcentaje_descuento,
       SUM(d.cantidad_pedido)                                           AS unidades,
       SUM(d.cantidad_pedido * d.precio_unitario)                       AS subtotal,
       ROUND(SUM(d.cantidad_pedido * d.precio_unitario)
             * pe.porcentaje_descuento / 100, 2)                        AS descuento,
       SUM(d.cantidad_pedido * d.precio_unitario)
       - ROUND(SUM(d.cantidad_pedido * d.precio_unitario)
             * pe.porcentaje_descuento / 100, 2)                        AS total
FROM pedido pe
JOIN estado_pedido ep  ON ep.id_estado_pedido = pe.estado_pedido_id_estado_pedido
JOIN detalle_pedido d  ON d.pedido_id_pedido  = pe.id_pedido
GROUP BY pe.id_pedido, pe.fecha_pedido, pe.miembro_id_miembro,
         ep.nombre_ep, pe.porcentaje_descuento;

-- ---------------------------------------------------------------------
-- 1. Ranking de miembros
-- Saldo de puntos (calculado desde movimiento_puntos), plan actual,
-- siguiente plan y cuántos puntos le faltan para alcanzarlo.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_ranking_miembros AS
SELECT RANK() OVER (ORDER BY s.saldo_puntos DESC)                     AS posicion,
       m.id_miembro,
       CONCAT(m.nombre_miembro, ' ', m.apellido_miembro)               AS miembro,
       m.cedula_miembro,
       p.nombre_plan                                                    AS plan_actual,
       s.saldo_puntos,
       (SELECT p2.nombre_plan
          FROM plan p2
         WHERE p2.puntos_minimos > s.saldo_puntos
         ORDER BY p2.puntos_minimos
         LIMIT 1)                                                       AS siguiente_plan,
       (SELECT MIN(p2.puntos_minimos)
          FROM plan p2
         WHERE p2.puntos_minimos > s.saldo_puntos) - s.saldo_puntos     AS puntos_faltantes
FROM miembro m
JOIN plan p ON p.id_plan = m.plan_id_plan
JOIN (SELECT m2.id_miembro,
             COALESCE(SUM(mp.puntos_mov), 0) AS saldo_puntos
        FROM miembro m2
        LEFT JOIN movimiento_puntos mp ON mp.miembro_id_miembro = m2.id_miembro
       GROUP BY m2.id_miembro) s ON s.id_miembro = m.id_miembro;

-- ---------------------------------------------------------------------
-- 2. Participación en eventos
-- Inscritos, asistentes, ocupación del cupo, tasa de asistencia y
-- puntos entregados por evento.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_participacion_eventos AS
SELECT e.id_evento,
       e.nombre_evento,
       e.fecha_evento,
       e.lugar_evento,
       e.estado_evento,
       e.cupo_evento,
       COUNT(i.miembro_id_miembro)                                      AS inscritos,
       COALESCE(SUM(i.asistio), 0)                                      AS asistentes,
       ROUND(100 * COUNT(i.miembro_id_miembro) / e.cupo_evento, 1)      AS pct_ocupacion,
       ROUND(100 * SUM(i.asistio) / NULLIF(COUNT(i.miembro_id_miembro), 0), 1) AS pct_asistencia,
       (SELECT COALESCE(SUM(mp.puntos_mov), 0)
          FROM movimiento_puntos mp
         WHERE mp.evento_id_evento = e.id_evento)                       AS puntos_entregados
FROM evento e
LEFT JOIN inscripcion_evento i ON i.evento_id_evento = e.id_evento
GROUP BY e.id_evento, e.nombre_evento, e.fecha_evento, e.lugar_evento,
         e.estado_evento, e.cupo_evento;

-- ---------------------------------------------------------------------
-- 3. Cumplimiento de retos
-- Participantes, cuántos completaron, porcentaje de cumplimiento,
-- avance promedio respecto a la meta y puntos entregados por reto.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_retos_completados AS
SELECT r.id_reto,
       r.nombre_reto,
       r.fecha_inicio,
       r.fecha_fin,
       CONCAT(r.meta_reto, ' ', r.unidad_reto)                          AS meta,
       r.puntos_reto,
       COUNT(pr.miembro_id_miembro)                                     AS participantes,
       COALESCE(SUM(pr.completado), 0)                                  AS completados,
       ROUND(100 * SUM(pr.completado) / NULLIF(COUNT(pr.miembro_id_miembro), 0), 1) AS pct_cumplimiento,
       ROUND(100 * AVG(LEAST(pr.progreso / r.meta_reto, 1)), 1)        AS avance_promedio_pct,
       (SELECT COALESCE(SUM(mp.puntos_mov), 0)
          FROM movimiento_puntos mp
         WHERE mp.reto_id_reto = r.id_reto)                             AS puntos_entregados
FROM reto r
LEFT JOIN participacion_reto pr ON pr.reto_id_reto = r.id_reto
GROUP BY r.id_reto, r.nombre_reto, r.fecha_inicio, r.fecha_fin,
         r.meta_reto, r.unidad_reto, r.puntos_reto;

-- ---------------------------------------------------------------------
-- 4. Ventas por plan
-- Cuánto compra cada plan (Normal, Pro, Extreme) y cuánto descuento
-- le cuesta a KAO. Excluye pedidos cancelados. Agrupa por el plan
-- actual del miembro.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_ventas_por_plan AS
SELECT p.id_plan,
       p.nombre_plan,
       p.porcentaje_descuento                                           AS descuento_plan_pct,
       COUNT(DISTINCT m.id_miembro)                                     AS miembros,
       COUNT(t.id_pedido)                                               AS pedidos,
       COALESCE(SUM(t.subtotal), 0)                                     AS ventas_brutas,
       COALESCE(SUM(t.descuento), 0)                                    AS descuento_otorgado,
       COALESCE(SUM(t.total), 0)                                        AS ventas_netas,
       ROUND(AVG(t.total), 2)                                           AS ticket_promedio
FROM plan p
LEFT JOIN miembro m          ON m.plan_id_plan = p.id_plan
LEFT JOIN v_pedido_totales t ON t.miembro_id_miembro = m.id_miembro
                            AND t.estado <> 'CANCELADO'
GROUP BY p.id_plan, p.nombre_plan, p.porcentaje_descuento;

-- ---------------------------------------------------------------------
-- 5. Productos más vendidos
-- Unidades vendidas, ingresos y stock actual por producto, con su
-- posición en el ranking. Excluye pedidos cancelados.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_productos_mas_vendidos AS
SELECT RANK() OVER (ORDER BY COALESCE(v.unidades, 0) DESC)              AS posicion,
       pr.id_producto,
       pr.nombre_producto,
       c.nombre_cp                                                      AS categoria,
       pr.precio_producto                                               AS precio_actual,
       COALESCE(v.unidades, 0)                                          AS unidades_vendidas,
       COALESCE(v.pedidos, 0)                                           AS pedidos,
       COALESCE(v.ingresos, 0)                                          AS ingresos_brutos,
       pr.stock_producto                                                AS stock_actual
FROM producto pr
JOIN categoria_producto c ON c.id_categoria_producto = pr.categoria_producto_id_categoria_producto
LEFT JOIN (SELECT d.producto_id_producto,
                  SUM(d.cantidad_pedido)                     AS unidades,
                  COUNT(DISTINCT d.pedido_id_pedido)         AS pedidos,
                  SUM(d.cantidad_pedido * d.precio_unitario) AS ingresos
             FROM detalle_pedido d
             JOIN pedido pe        ON pe.id_pedido = d.pedido_id_pedido
             JOIN estado_pedido ep ON ep.id_estado_pedido = pe.estado_pedido_id_estado_pedido
            WHERE ep.nombre_ep <> 'CANCELADO'
            GROUP BY d.producto_id_producto) v ON v.producto_id_producto = pr.id_producto;

-- #################### PARTE 3. STORED PROCEDURES Y TRIGGERS ####################
-- =====================================================================
-- KAO Fidelización — Stored procedures transaccionales y triggers
-- Ejecutar después de kao_corregido.sql y kao_vistas.sql (esquema mydb)
--
-- Patrón que siguen TODOS los procedimientos:
--   1. EXIT HANDLER FOR SQLEXCEPTION -> ROLLBACK + RESIGNAL
--      (cualquier error, propio o de MySQL, deshace todo y llega a Node)
--   2. START TRANSACTION
--   3. Validar las condiciones del negocio (bloqueando filas con FOR UPDATE)
--   4. Hacer cada modificación y COMPROBARLA con ROW_COUNT():
--      si no afectó exactamente las filas esperadas -> SIGNAL -> ROLLBACK
--   5. Verificación final del resultado completo -> si no cuadra, ROLLBACK
--   6. COMMIT
--
-- Procedimientos (modificador que demuestra):
--   1. sp_registrar_miembro     INSERT  registro de un miembro nuevo
--   2. sp_registrar_asistencia  UPDATE+INSERT  asistencia confirmada y puntos
--   3. sp_completar_reto        UPDATE+INSERT  avance de un reto y puntos al completarlo
--   4. sp_crear_pedido          INSERT+UPDATE  compra (descuento del plan + control de stock)
--   5. sp_cancelar_pedido       UPDATE  cancela un pedido y devuelve el stock
--   6. sp_inscribir_evento      INSERT  inscripción con control de cupo
--   7. sp_cancelar_inscripcion  DELETE  el miembro se retira de un evento
--   8. sp_unirse_reto           INSERT  el miembro se une a un reto
--   9. sp_eliminar_evento       DELETE  marketing elimina un evento creado por error
-- Triggers:
--   trg_movimiento_actualiza_plan  AFTER INSERT  movimiento_puntos  sube de plan según el saldo
--   trg_miembro_valida_plan        BEFORE UPDATE miembro            el plan solo puede ser el del saldo
--   trg_evento_valida_cambios      BEFORE UPDATE evento             cupo, puntos y estados coherentes
--   trg_reto_valida_cambios        BEFORE UPDATE reto               meta y puntos fijos si ya se completó
--   trg_evento_no_borrar           BEFORE DELETE evento             no borrar con inscritos o puntos
--   trg_reto_no_borrar             BEFORE DELETE reto               no borrar con participantes o puntos
--   trg_pedido_no_borrar           BEFORE DELETE pedido             los pedidos se cancelan, no se borran
-- =====================================================================
USE `mydb`;

DROP PROCEDURE IF EXISTS sp_registrar_miembro;
DROP PROCEDURE IF EXISTS sp_registrar_asistencia;
DROP PROCEDURE IF EXISTS sp_completar_reto;
DROP PROCEDURE IF EXISTS sp_crear_pedido;
DROP PROCEDURE IF EXISTS sp_cancelar_pedido;
DROP PROCEDURE IF EXISTS sp_inscribir_evento;
DROP PROCEDURE IF EXISTS sp_cancelar_inscripcion;
DROP PROCEDURE IF EXISTS sp_unirse_reto;
DROP PROCEDURE IF EXISTS sp_eliminar_evento;
DROP TRIGGER   IF EXISTS trg_movimiento_actualiza_plan;
DROP TRIGGER   IF EXISTS trg_miembro_valida_plan;
DROP TRIGGER   IF EXISTS trg_evento_valida_cambios;
DROP TRIGGER   IF EXISTS trg_reto_valida_cambios;
DROP TRIGGER   IF EXISTS trg_evento_no_borrar;
DROP TRIGGER   IF EXISTS trg_reto_no_borrar;
DROP TRIGGER   IF EXISTS trg_pedido_no_borrar;

DELIMITER $$

-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- ---------------------------------------------------------------------
-- Cada vez que el miembro gana puntos, recalcula su saldo y le asigna el
-- plan que le corresponde. Es la desnormalización controlada: plan_id_plan
-- se guarda en miembro por rendimiento y este trigger lo mantiene correcto.
-- Corre dentro de la misma transacción del SP: si falla, todo se deshace.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_movimiento_actualiza_plan
AFTER INSERT ON movimiento_puntos
FOR EACH ROW
BEGIN
    DECLARE v_saldo   INT UNSIGNED;
    DECLARE v_id_plan INT UNSIGNED;

    SELECT COALESCE(SUM(puntos_mov), 0) INTO v_saldo
      FROM movimiento_puntos
     WHERE miembro_id_miembro = NEW.miembro_id_miembro;

    SELECT id_plan INTO v_id_plan
      FROM plan
     WHERE puntos_minimos <= v_saldo
     ORDER BY puntos_minimos DESC
     LIMIT 1;

    UPDATE miembro
       SET plan_id_plan = v_id_plan
     WHERE id_miembro = NEW.miembro_id_miembro
       AND plan_id_plan <> v_id_plan;
END$$

-- ---------------------------------------------------------------------
-- Un evento con inscritos o con puntos entregados no se borra: se perdería
-- el historial. Debe cambiarse a CANCELADO.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_evento_no_borrar
BEFORE DELETE ON evento
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM movimiento_puntos WHERE evento_id_evento = OLD.id_evento) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede eliminar: el evento ya entregó puntos a sus asistentes';
    END IF;
    IF EXISTS (SELECT 1 FROM inscripcion_evento WHERE evento_id_evento = OLD.id_evento) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede eliminar: el evento tiene miembros inscritos. Cámbialo a CANCELADO';
    END IF;
END$$

CREATE TRIGGER trg_reto_no_borrar
BEFORE DELETE ON reto
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM movimiento_puntos WHERE reto_id_reto = OLD.id_reto) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede eliminar: el reto ya entregó puntos';
    END IF;
    IF EXISTS (SELECT 1 FROM participacion_reto WHERE reto_id_reto = OLD.id_reto) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede eliminar: el reto tiene participantes';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Protege la desnormalización: el plan de un miembro solo puede cambiar
-- al plan que corresponde a su saldo de puntos. Un UPDATE manual que
-- intente poner otro plan es rechazado.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_miembro_valida_plan
BEFORE UPDATE ON miembro
FOR EACH ROW
BEGIN
    DECLARE v_saldo   INT UNSIGNED;
    DECLARE v_id_plan INT UNSIGNED;

    IF NEW.plan_id_plan <> OLD.plan_id_plan THEN
        SELECT COALESCE(SUM(puntos_mov), 0) INTO v_saldo
          FROM movimiento_puntos
         WHERE miembro_id_miembro = NEW.id_miembro;

        SELECT id_plan INTO v_id_plan
          FROM plan
         WHERE puntos_minimos <= v_saldo
         ORDER BY puntos_minimos DESC
         LIMIT 1;

        IF NEW.plan_id_plan <> v_id_plan THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'El plan no corresponde al saldo de puntos del miembro';
        END IF;
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Reglas al editar un evento (CRUD de marketing)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_evento_valida_cambios
BEFORE UPDATE ON evento
FOR EACH ROW
BEGIN
    DECLARE v_inscritos INT DEFAULT 0;
    DECLARE v_entrego   INT DEFAULT 0;

    SELECT COUNT(*) INTO v_inscritos FROM inscripcion_evento WHERE evento_id_evento = OLD.id_evento;
    SELECT COUNT(*) INTO v_entrego   FROM movimiento_puntos  WHERE evento_id_evento = OLD.id_evento;

    IF NEW.cupo_evento < v_inscritos THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El cupo no puede ser menor que el número de inscritos';
    END IF;
    IF NEW.puntos <> OLD.puntos AND v_entrego > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se pueden cambiar los puntos de un evento que ya los entregó';
    END IF;
    IF NEW.estado_evento = 'CANCELADO' AND OLD.estado_evento <> 'CANCELADO' AND v_entrego > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede cancelar un evento que ya entregó puntos';
    END IF;
    IF OLD.estado_evento = 'CANCELADO' AND NEW.estado_evento <> 'CANCELADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Un evento cancelado no se puede reactivar; crea uno nuevo';
    END IF;
    IF NEW.estado_evento = 'FINALIZADO' AND NEW.fecha_evento > NOW() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Un evento no puede finalizar antes de su fecha';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Reglas al editar un reto: si alguien ya lo completó, la meta y los
-- puntos quedan fijos (cambiarlos haría injusto el historial)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_reto_valida_cambios
BEFORE UPDATE ON reto
FOR EACH ROW
BEGIN
    IF (NEW.meta_reto <> OLD.meta_reto OR NEW.puntos_reto <> OLD.puntos_reto
        OR NEW.unidad_reto <> OLD.unidad_reto)
       AND EXISTS (SELECT 1 FROM participacion_reto
                    WHERE reto_id_reto = OLD.id_reto AND completado = 1) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede cambiar la meta ni los puntos: el reto ya fue completado por miembros';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Los pedidos son registros contables: nunca se borran, se cancelan.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_pedido_no_borrar
BEFORE DELETE ON pedido
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Los pedidos no se eliminan; usa la cancelación';
END$$

-- =====================================================================
-- 1. sp_registrar_miembro
-- Crea el usuario (rol MIEMBRO) y su perfil de miembro (plan inicial).
-- p_password_hash: hash bcrypt generado en Node (MySQL no tiene bcrypt).
-- =====================================================================
CREATE PROCEDURE sp_registrar_miembro(
    IN  p_email          VARCHAR(150),
    IN  p_password_hash  CHAR(60),
    IN  p_cedula         CHAR(10),
    IN  p_nombre         VARCHAR(65),
    IN  p_apellido       VARCHAR(65),
    IN  p_telefono       VARCHAR(25),
    IN  p_fecha_nac      DATE,
    IN  p_talla          VARCHAR(15),
    OUT p_id_miembro     INT UNSIGNED
)
BEGIN
    DECLARE v_id_rol     INT UNSIGNED DEFAULT NULL;
    DECLARE v_id_plan    INT UNSIGNED DEFAULT NULL;
    DECLARE v_id_usuario INT UNSIGNED DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Condiciones
    IF p_password_hash IS NULL OR CHAR_LENGTH(p_password_hash) <> 60
       OR LEFT(p_password_hash, 4) NOT IN ('$2a$', '$2b$', '$2y$') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La contraseña debe llegar como hash bcrypt';
    END IF;
    IF p_email IS NULL OR p_email NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo no es válido';
    END IF;
    IF p_cedula IS NULL OR p_cedula NOT REGEXP '^[0-9]{10}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cédula debe tener 10 dígitos';
    END IF;
    IF TRIM(COALESCE(p_nombre, '')) = '' OR TRIM(COALESCE(p_apellido, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre y el apellido son obligatorios';
    END IF;

    SELECT id_rol  INTO v_id_rol  FROM rol  WHERE nombre_rol = 'MIEMBRO';
    SELECT id_plan INTO v_id_plan FROM plan ORDER BY puntos_minimos LIMIT 1;
    IF v_id_rol IS NULL OR v_id_plan IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Faltan el rol MIEMBRO o los planes en la base';
    END IF;

    -- Paso 1: usuario
    INSERT INTO usuario (email_usr, password_usr, rol_id_rol)
    VALUES (LOWER(TRIM(p_email)), p_password_hash, v_id_rol);
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo crear el usuario';
    END IF;
    SET v_id_usuario = LAST_INSERT_ID();

    -- Paso 2: miembro
    INSERT INTO miembro (cedula_miembro, nombre_miembro, apellido_miembro,
                         telefono_miembro, fecha_nacimiento, talla,
                         usuario_id_usuario, plan_id_plan)
    VALUES (p_cedula, TRIM(p_nombre), TRIM(p_apellido),
            p_telefono, p_fecha_nac, p_talla, v_id_usuario, v_id_plan);
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo crear el perfil de miembro';
    END IF;
    SET p_id_miembro = LAST_INSERT_ID();

    -- Verificación final: el usuario existe con su perfil enlazado
    IF (SELECT COUNT(*) FROM usuario u JOIN miembro m ON m.usuario_id_usuario = u.id_usuario
         WHERE u.id_usuario = v_id_usuario AND m.id_miembro = p_id_miembro) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro quedó incompleto';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 2. sp_registrar_asistencia
-- Marketing confirma que un miembro inscrito asistió al evento: se marca
-- la asistencia y se registran los puntos (el trigger actualiza el plan).
-- =====================================================================
CREATE PROCEDURE sp_registrar_asistencia(
    IN  p_id_miembro   INT UNSIGNED,
    IN  p_id_evento    INT UNSIGNED,
    OUT p_saldo        INT UNSIGNED,
    OUT p_plan         VARCHAR(45)
)
BEGIN
    DECLARE v_estado   VARCHAR(20)  DEFAULT NULL;
    DECLARE v_fecha    DATETIME     DEFAULT NULL;
    DECLARE v_puntos   INT UNSIGNED DEFAULT NULL;
    DECLARE v_nombre   VARCHAR(100) DEFAULT NULL;
    DECLARE v_asistio  TINYINT      DEFAULT NULL;
    DECLARE v_activo   TINYINT      DEFAULT NULL;
    DECLARE v_plan_esp INT UNSIGNED DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Condiciones
    SELECT u.activo INTO v_activo
      FROM miembro m JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
     WHERE m.id_miembro = p_id_miembro;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro no existe';
    END IF;
    IF v_activo = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro está inactivo';
    END IF;

    SELECT estado_evento, fecha_evento, puntos, nombre_evento
      INTO v_estado, v_fecha, v_puntos, v_nombre
      FROM evento WHERE id_evento = p_id_evento
       FOR UPDATE;
    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento no existe';
    END IF;
    IF v_estado = 'CANCELADO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento fue cancelado';
    END IF;
    IF v_fecha > NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento todavía no se realiza';
    END IF;

    SELECT asistio INTO v_asistio
      FROM inscripcion_evento
     WHERE miembro_id_miembro = p_id_miembro AND evento_id_evento = p_id_evento
       FOR UPDATE;
    IF v_asistio IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro no está inscrito en este evento';
    END IF;
    IF v_asistio = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La asistencia ya fue registrada';
    END IF;

    -- Paso 1: marcar asistencia
    UPDATE inscripcion_evento
       SET asistio = 1
     WHERE miembro_id_miembro = p_id_miembro AND evento_id_evento = p_id_evento
       AND asistio = 0;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo marcar la asistencia';
    END IF;

    -- Paso 2: entregar los puntos (dispara trg_movimiento_actualiza_plan)
    INSERT INTO movimiento_puntos (puntos_mov, descripcion_mov, miembro_id_miembro, evento_id_evento)
    VALUES (v_puntos, CONCAT('Asistencia: ', v_nombre), p_id_miembro, p_id_evento);
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudieron registrar los puntos';
    END IF;

    -- Verificación final: el plan guardado corresponde al nuevo saldo
    SELECT COALESCE(SUM(puntos_mov), 0) INTO p_saldo
      FROM movimiento_puntos WHERE miembro_id_miembro = p_id_miembro;
    SELECT id_plan INTO v_plan_esp
      FROM plan WHERE puntos_minimos <= p_saldo ORDER BY puntos_minimos DESC LIMIT 1;
    SELECT p.nombre_plan INTO p_plan
      FROM miembro m JOIN plan p ON p.id_plan = m.plan_id_plan
     WHERE m.id_miembro = p_id_miembro AND m.plan_id_plan = v_plan_esp;
    IF p_plan IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El plan del miembro no se actualizó correctamente';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 3. sp_completar_reto
-- Registra el avance de un miembro en un reto. Si alcanza la meta, marca el
-- reto como completado y entrega los puntos (el trigger actualiza el plan).
-- =====================================================================
CREATE PROCEDURE sp_completar_reto(
    IN  p_id_miembro   INT UNSIGNED,
    IN  p_id_reto      INT UNSIGNED,
    IN  p_progreso     DECIMAL(8,2),
    OUT p_completado   TINYINT,
    OUT p_saldo        INT UNSIGNED,
    OUT p_plan         VARCHAR(45)
)
BEGIN
    DECLARE v_inicio      DATE          DEFAULT NULL;
    DECLARE v_fin         DATE          DEFAULT NULL;
    DECLARE v_meta        DECIMAL(8,2)  DEFAULT NULL;
    DECLARE v_puntos      INT UNSIGNED  DEFAULT NULL;
    DECLARE v_nombre      VARCHAR(100)  DEFAULT NULL;
    DECLARE v_prog_actual DECIMAL(8,2)  DEFAULT NULL;
    DECLARE v_comp_actual TINYINT       DEFAULT NULL;
    DECLARE v_plan_esp    INT UNSIGNED  DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Condiciones
    SELECT fecha_inicio, fecha_fin, meta_reto, puntos_reto, nombre_reto
      INTO v_inicio, v_fin, v_meta, v_puntos, v_nombre
      FROM reto WHERE id_reto = p_id_reto
       FOR UPDATE;
    IF v_meta IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El reto no existe';
    END IF;
    IF CURDATE() < v_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El reto todavía no empieza';
    END IF;
    IF CURDATE() > DATE_ADD(v_fin, INTERVAL 7 DAY) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El plazo para registrar avances de este reto terminó';
    END IF;

    SELECT progreso, completado INTO v_prog_actual, v_comp_actual
      FROM participacion_reto
     WHERE miembro_id_miembro = p_id_miembro AND reto_id_reto = p_id_reto
       FOR UPDATE;
    IF v_prog_actual IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro no participa en este reto';
    END IF;
    IF v_comp_actual = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El reto ya fue completado';
    END IF;
    IF p_progreso IS NULL OR p_progreso <= v_prog_actual THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nuevo avance debe ser mayor al registrado';
    END IF;

    SET p_completado = IF(p_progreso >= v_meta, 1, 0);

    -- Paso 1: actualizar el avance (y completar si llegó a la meta)
    UPDATE participacion_reto
       SET progreso         = p_progreso,
           completado       = p_completado,
           fecha_completado = IF(p_completado = 1, NOW(), NULL)
     WHERE miembro_id_miembro = p_id_miembro AND reto_id_reto = p_id_reto
       AND completado = 0;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo actualizar el avance';
    END IF;

    -- Paso 2: si completó, entregar los puntos
    IF p_completado = 1 THEN
        INSERT INTO movimiento_puntos (puntos_mov, descripcion_mov, miembro_id_miembro, reto_id_reto)
        VALUES (v_puntos, CONCAT('Reto completado: ', v_nombre), p_id_miembro, p_id_reto);
        IF ROW_COUNT() <> 1 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudieron registrar los puntos del reto';
        END IF;
    END IF;

    -- Verificación final: el plan guardado corresponde al saldo
    SELECT COALESCE(SUM(puntos_mov), 0) INTO p_saldo
      FROM movimiento_puntos WHERE miembro_id_miembro = p_id_miembro;
    SELECT id_plan INTO v_plan_esp
      FROM plan WHERE puntos_minimos <= p_saldo ORDER BY puntos_minimos DESC LIMIT 1;
    SELECT p.nombre_plan INTO p_plan
      FROM miembro m JOIN plan p ON p.id_plan = m.plan_id_plan
     WHERE m.id_miembro = p_id_miembro AND m.plan_id_plan = v_plan_esp;
    IF p_plan IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El plan del miembro no se actualizó correctamente';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 4. sp_crear_pedido
-- Compra en la tienda. p_items es el carrito en JSON, por ejemplo:
--   '[{"id_producto": 1, "cantidad": 2}, {"id_producto": 18, "cantidad": 1}]'
-- Aplica el descuento del plan actual del miembro, guarda el precio de cada
-- producto y descuenta el stock. Si un solo producto no cumple, se deshace
-- TODO el pedido.
-- =====================================================================
CREATE PROCEDURE sp_crear_pedido(
    IN  p_id_miembro  INT UNSIGNED,
    IN  p_items       JSON,
    OUT p_id_pedido   INT UNSIGNED,
    OUT p_total       DECIMAL(10,2)
)
BEGIN
    DECLARE v_activo     TINYINT       DEFAULT NULL;
    DECLARE v_descuento  DECIMAL(5,2)  DEFAULT NULL;
    DECLARE v_id_estado  INT UNSIGNED  DEFAULT NULL;
    DECLARE v_n_items    INT           DEFAULT 0;
    DECLARE v_i          INT           DEFAULT 0;
    DECLARE v_id_prod    INT UNSIGNED;
    DECLARE v_cantidad   INT;
    DECLARE v_nombre     VARCHAR(100);
    DECLARE v_precio     DECIMAL(10,2);
    DECLARE v_stock      INT UNSIGNED;
    DECLARE v_estado_p   TINYINT;
    DECLARE v_unidades   INT           DEFAULT 0;
    DECLARE v_msg        VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Condiciones del miembro y del carrito
    SELECT u.activo, p.porcentaje_descuento INTO v_activo, v_descuento
      FROM miembro m
      JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
      JOIN plan p    ON p.id_plan    = m.plan_id_plan
     WHERE m.id_miembro = p_id_miembro;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro no existe';
    END IF;
    IF v_activo = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro está inactivo';
    END IF;

    IF p_items IS NULL OR JSON_VALID(p_items) = 0 OR JSON_TYPE(p_items) <> 'ARRAY'
       OR JSON_LENGTH(p_items) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El carrito está vacío o no es válido';
    END IF;
    SET v_n_items = JSON_LENGTH(p_items);

    SELECT id_estado_pedido INTO v_id_estado FROM estado_pedido WHERE nombre_ep = 'PAGADO';
    IF v_id_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Falta el estado PAGADO en la base';
    END IF;

    -- Paso 1: cabecera del pedido con el descuento vigente del plan
    INSERT INTO pedido (porcentaje_descuento, miembro_id_miembro, estado_pedido_id_estado_pedido)
    VALUES (v_descuento, p_id_miembro, v_id_estado);
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo crear el pedido';
    END IF;
    SET p_id_pedido = LAST_INSERT_ID();

    -- Paso 2: cada producto del carrito
    WHILE v_i < v_n_items DO
        SET v_id_prod  = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].id_producto')));
        SET v_cantidad = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].cantidad')));
        SET v_nombre = NULL, v_precio = NULL, v_stock = NULL, v_estado_p = NULL;

        IF v_id_prod IS NULL OR v_cantidad IS NULL OR v_cantidad <= 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cada producto del carrito necesita id y cantidad mayor a 0';
        END IF;

        -- Bloquea la fila del producto hasta el COMMIT/ROLLBACK: nadie más
        -- puede vender ese stock mientras este pedido se procesa
        SELECT nombre_producto, precio_producto, stock_producto, estado_producto
          INTO v_nombre, v_precio, v_stock, v_estado_p
          FROM producto WHERE id_producto = v_id_prod
           FOR UPDATE;

        IF v_nombre IS NULL THEN
            SET v_msg = CONCAT('El producto ', v_id_prod, ' no existe');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
        IF v_estado_p = 0 THEN
            SET v_msg = CONCAT(v_nombre, ' no está disponible');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
        IF v_stock < v_cantidad THEN
            SET v_msg = CONCAT('Stock insuficiente de ', v_nombre, ': disponible ', v_stock,
                               ', solicitado ', v_cantidad);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
        IF EXISTS (SELECT 1 FROM detalle_pedido
                    WHERE pedido_id_pedido = p_id_pedido AND producto_id_producto = v_id_prod) THEN
            SET v_msg = CONCAT(v_nombre, ' está repetido en el carrito');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        -- 2a. línea del pedido con el precio de hoy (precio histórico)
        INSERT INTO detalle_pedido (pedido_id_pedido, producto_id_producto, cantidad_pedido, precio_unitario)
        VALUES (p_id_pedido, v_id_prod, v_cantidad, v_precio);
        IF ROW_COUNT() <> 1 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo registrar el detalle del pedido';
        END IF;

        -- 2b. descontar stock; la condición stock >= cantidad es una segunda barrera
        UPDATE producto
           SET stock_producto = stock_producto - v_cantidad
         WHERE id_producto = v_id_prod
           AND stock_producto >= v_cantidad;
        IF ROW_COUNT() <> 1 THEN
            SET v_msg = CONCAT('No se pudo descontar el stock de ', v_nombre);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        SET v_unidades = v_unidades + v_cantidad;
        SET v_i = v_i + 1;
    END WHILE;

    -- Verificación final: el detalle tiene todas las líneas y unidades del carrito
    IF (SELECT COUNT(*) FROM detalle_pedido WHERE pedido_id_pedido = p_id_pedido) <> v_n_items
       OR (SELECT SUM(cantidad_pedido) FROM detalle_pedido WHERE pedido_id_pedido = p_id_pedido) <> v_unidades THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle del pedido no coincide con el carrito';
    END IF;

    SELECT total INTO p_total FROM v_pedido_totales WHERE id_pedido = p_id_pedido;
    IF p_total IS NULL OR p_total <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El total del pedido no es válido';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 5. sp_cancelar_pedido
-- Cancela un pedido que aún no se envía y devuelve el stock de cada producto.
-- p_id_miembro: el miembro que cancela su propio pedido.
--               NULL cuando cancela marketing (puede cancelar cualquiera).
-- =====================================================================
CREATE PROCEDURE sp_cancelar_pedido(
    IN p_id_pedido   INT UNSIGNED,
    IN p_id_miembro  INT UNSIGNED
)
BEGIN
    DECLARE v_dueno       INT UNSIGNED DEFAULT NULL;
    DECLARE v_estado      VARCHAR(45)  DEFAULT NULL;
    DECLARE v_id_cancel   INT UNSIGNED DEFAULT NULL;
    DECLARE v_lineas      INT          DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Condiciones
    SELECT pe.miembro_id_miembro, ep.nombre_ep INTO v_dueno, v_estado
      FROM pedido pe
      JOIN estado_pedido ep ON ep.id_estado_pedido = pe.estado_pedido_id_estado_pedido
     WHERE pe.id_pedido = p_id_pedido
       FOR UPDATE;
    IF v_dueno IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido no existe';
    END IF;
    IF p_id_miembro IS NOT NULL AND p_id_miembro <> v_dueno THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido no pertenece a este miembro';
    END IF;
    IF v_estado = 'CANCELADO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido ya está cancelado';
    END IF;
    IF v_estado NOT IN ('PENDIENTE', 'PAGADO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido ya fue enviado y no se puede cancelar';
    END IF;

    SELECT id_estado_pedido INTO v_id_cancel FROM estado_pedido WHERE nombre_ep = 'CANCELADO';
    IF v_id_cancel IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Falta el estado CANCELADO en la base';
    END IF;

    SELECT COUNT(*) INTO v_lineas FROM detalle_pedido WHERE pedido_id_pedido = p_id_pedido;
    IF v_lineas = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido no tiene productos';
    END IF;

    -- Paso 1: devolver el stock de cada producto del pedido
    UPDATE producto pr
      JOIN detalle_pedido d ON d.producto_id_producto = pr.id_producto
       SET pr.stock_producto = pr.stock_producto + d.cantidad_pedido
     WHERE d.pedido_id_pedido = p_id_pedido;
    IF ROW_COUNT() <> v_lineas THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo devolver el stock de todos los productos';
    END IF;

    -- Paso 2: marcar el pedido como cancelado
    UPDATE pedido
       SET estado_pedido_id_estado_pedido = v_id_cancel
     WHERE id_pedido = p_id_pedido
       AND estado_pedido_id_estado_pedido <> v_id_cancel;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo cambiar el estado del pedido';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 6. sp_inscribir_evento  (INSERT)
-- El miembro se inscribe en un evento programado, si hay cupo.
-- La fila del evento se bloquea (FOR UPDATE) para que dos inscripciones
-- simultáneas no superen el cupo.
-- =====================================================================
CREATE PROCEDURE sp_inscribir_evento(
    IN  p_id_miembro       INT UNSIGNED,
    IN  p_id_evento        INT UNSIGNED,
    OUT p_cupos_restantes  INT
)
BEGIN
    DECLARE v_activo    TINYINT      DEFAULT NULL;
    DECLARE v_estado    VARCHAR(20)  DEFAULT NULL;
    DECLARE v_fecha     DATETIME     DEFAULT NULL;
    DECLARE v_cupo      INT          DEFAULT NULL;
    DECLARE v_inscritos INT          DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT u.activo INTO v_activo
      FROM miembro m JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
     WHERE m.id_miembro = p_id_miembro;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro no existe';
    END IF;
    IF v_activo = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro está inactivo';
    END IF;

    SELECT estado_evento, fecha_evento, cupo_evento INTO v_estado, v_fecha, v_cupo
      FROM evento WHERE id_evento = p_id_evento
       FOR UPDATE;
    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento no existe';
    END IF;
    IF v_estado <> 'PROGRAMADO' OR v_fecha <= NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento ya no acepta inscripciones';
    END IF;
    IF EXISTS (SELECT 1 FROM inscripcion_evento
                WHERE miembro_id_miembro = p_id_miembro AND evento_id_evento = p_id_evento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya estás inscrito en este evento';
    END IF;

    SELECT COUNT(*) INTO v_inscritos FROM inscripcion_evento WHERE evento_id_evento = p_id_evento;
    IF v_inscritos >= v_cupo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento no tiene cupos disponibles';
    END IF;

    INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento)
    VALUES (p_id_miembro, p_id_evento);
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo registrar la inscripción';
    END IF;

    -- Verificación final: no se superó el cupo
    SELECT v_cupo - COUNT(*) INTO p_cupos_restantes
      FROM inscripcion_evento WHERE evento_id_evento = p_id_evento;
    IF p_cupos_restantes < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Se superó el cupo del evento';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 7. sp_cancelar_inscripcion  (DELETE)
-- El miembro se retira de un evento que todavía no ocurre.
-- =====================================================================
CREATE PROCEDURE sp_cancelar_inscripcion(
    IN p_id_miembro  INT UNSIGNED,
    IN p_id_evento   INT UNSIGNED
)
BEGIN
    DECLARE v_asistio TINYINT  DEFAULT NULL;
    DECLARE v_fecha   DATETIME DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT i.asistio, e.fecha_evento INTO v_asistio, v_fecha
      FROM inscripcion_evento i
      JOIN evento e ON e.id_evento = i.evento_id_evento
     WHERE i.miembro_id_miembro = p_id_miembro AND i.evento_id_evento = p_id_evento
       FOR UPDATE;
    IF v_asistio IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe esa inscripción';
    END IF;
    IF v_asistio = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede retirar: la asistencia ya fue registrada';
    END IF;
    IF v_fecha <= NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede retirar de un evento que ya ocurrió';
    END IF;

    DELETE FROM inscripcion_evento
     WHERE miembro_id_miembro = p_id_miembro AND evento_id_evento = p_id_evento
       AND asistio = 0;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo eliminar la inscripción';
    END IF;

    -- Verificación final
    IF EXISTS (SELECT 1 FROM inscripcion_evento
                WHERE miembro_id_miembro = p_id_miembro AND evento_id_evento = p_id_evento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La inscripción no se eliminó';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 8. sp_unirse_reto  (INSERT)
-- El miembro se une a un reto que todavía no termina.
-- =====================================================================
CREATE PROCEDURE sp_unirse_reto(
    IN p_id_miembro  INT UNSIGNED,
    IN p_id_reto     INT UNSIGNED
)
BEGIN
    DECLARE v_activo TINYINT DEFAULT NULL;
    DECLARE v_fin    DATE    DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT u.activo INTO v_activo
      FROM miembro m JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
     WHERE m.id_miembro = p_id_miembro;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro no existe';
    END IF;
    IF v_activo = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El miembro está inactivo';
    END IF;

    SELECT fecha_fin INTO v_fin FROM reto WHERE id_reto = p_id_reto FOR UPDATE;
    IF v_fin IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El reto no existe';
    END IF;
    IF CURDATE() > v_fin THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El reto ya terminó';
    END IF;
    IF EXISTS (SELECT 1 FROM participacion_reto
                WHERE miembro_id_miembro = p_id_miembro AND reto_id_reto = p_id_reto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya participas en este reto';
    END IF;

    INSERT INTO participacion_reto (miembro_id_miembro, reto_id_reto)
    VALUES (p_id_miembro, p_id_reto);
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo registrar la participación';
    END IF;

    COMMIT;
END$$

-- =====================================================================
-- 9. sp_eliminar_evento  (DELETE, marketing)
-- Elimina un evento creado por error. Si tiene inscritos o entregó puntos,
-- trg_evento_no_borrar lo impide y el handler hace ROLLBACK.
-- =====================================================================
CREATE PROCEDURE sp_eliminar_evento(
    IN p_id_evento INT UNSIGNED
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_existe FROM evento WHERE id_evento = p_id_evento FOR UPDATE;
    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El evento no existe';
    END IF;

    DELETE FROM evento WHERE id_evento = p_id_evento;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pudo eliminar el evento';
    END IF;

    COMMIT;
END$$

DELIMITER ;

-- #################### PARTE 4. DATOS DE PRUEBA ####################
-- =====================================================================
-- KAO Fidelización — Datos de prueba
-- Ejecutar sobre una base recién creada con kao_corregido.sql
-- Contraseña de TODOS los usuarios de prueba: Kao2026!
-- (cada usuario tiene su propio hash bcrypt, con sal distinta)
-- Marketing: marketing@kao.ec · eventos@kao.ec · tienda@kao.ec
-- =====================================================================
USE `mydb`;
SET NAMES utf8mb4;

-- ------------------------------------------------ diccionarios
INSERT INTO rol (id_rol, nombre_rol, descripcion_rol) VALUES
  (1, 'MIEMBRO', 'Participa del programa, gana puntos y compra en la tienda'),
  (2, 'MARKETING', 'Crea eventos, retos, productos y consulta reportes');

INSERT INTO categoria_producto (id_categoria_producto, nombre_cp, descripcion_cp) VALUES
  (1, 'Ropa', 'Camisetas, shorts, licras y chaquetas deportivas'),
  (2, 'Calzado', 'Zapatillas de running, training y trail'),
  (3, 'Accesorios', 'Botellas, mochilas, gorras y relojes'),
  (4, 'Máquinas', 'Caminadoras, bicicletas estáticas y elípticas'),
  (5, 'Equipamiento', 'Mancuernas, colchonetas, ligas y balones');

INSERT INTO estado_pedido (id_estado_pedido, nombre_ep) VALUES
  (1, 'PENDIENTE'),
  (2, 'PAGADO'),
  (3, 'ENVIADO'),
  (4, 'ENTREGADO'),
  (5, 'CANCELADO');

-- ------------------------------------------------ planes y beneficios
INSERT INTO plan (id_plan, nombre_plan, puntos_minimos, porcentaje_descuento, color) VALUES
  (1, 'Normal', 0, 0.0, '#78909C'),
  (2, 'Pro', 1000, 10.0, '#1E88E5'),
  (3, 'Extreme', 2500, 20.0, '#E53935');

INSERT INTO beneficio (id_beneficio, nombre_beneficio, descripcion_beneficio, tipo_beneficio) VALUES
  (1, 'Descuento en tienda', 'Descuento sobre el total de cada compra', 'DESCUENTO'),
  (2, 'Envío gratis', 'Envío sin costo a todo el Ecuador', 'ENVIO'),
  (3, 'Preventa exclusiva', 'Acceso anticipado a nuevas colecciones', 'PREVENTA'),
  (4, 'Kit de bienvenida', 'Camiseta y botella KAO al ingresar al plan', 'KIT'),
  (5, 'Inscripción prioritaria', 'Cupo asegurado en eventos con alta demanda', 'EVENTO'),
  (6, 'Evento VIP anual', 'Invitación al encuentro anual de atletas KAO', 'EVENTO_VIP'),
  (7, 'Asesoría deportiva', 'Sesión mensual con un entrenador certificado', 'ASESORIA'),
  (8, 'Regalo de cumpleaños', 'Cupón especial en el mes de cumpleaños', 'REGALO');

INSERT INTO plan_beneficio (plan_id_plan, beneficio_id_beneficio, detalle_pb) VALUES
  (1, 4, 'Botella KAO al registrarse'),
  (1, 8, 'Cupón de 5% en el mes de cumpleaños'),
  (2, 1, '10% en todas las compras'),
  (2, 2, '2 envíos gratis al mes'),
  (2, 3, 'Preventa 48 horas antes'),
  (2, 4, 'Camiseta Dry KAO al subir a Pro'),
  (2, 8, 'Cupón de 10% en el mes de cumpleaños'),
  (3, 1, '20% en todas las compras'),
  (3, 2, 'Envíos gratis ilimitados'),
  (3, 3, 'Preventa 1 semana antes'),
  (3, 4, 'Kit completo: camiseta, gorra y mochila'),
  (3, 5, 'Cupo asegurado en todos los eventos'),
  (3, 6, 'Invitación con un acompañante'),
  (3, 7, 'Una sesión mensual'),
  (3, 8, 'Cupón de 20% en el mes de cumpleaños');

-- ------------------------------------------------ usuarios (3 de marketing + 60 miembros)
INSERT INTO usuario (id_usuario, email_usr, password_usr, activo, fecha_registro, ultimo_acceso, rol_id_rol) VALUES
  (1, 'marketing@kao.ec', '$2b$10$SYsilaVK06sYtpW.k6fliOGUTpksBIffJ4pORzDgO16CnZAmeBG5G', 1, '2026-01-05 09:00:00', '2026-11-20 17:30:00', 2),
  (2, 'eventos@kao.ec', '$2b$10$Tq.5poSiUpVYWpRGh2/2UuB4b2l7E8d3GTpT7K7/bdumEnM2fgMeq', 1, '2026-01-05 09:00:00', '2026-11-20 17:30:00', 2),
  (3, 'tienda@kao.ec', '$2b$10$2aOu65KWXjKyPhR0opYQlukxS6etsBS/LWLtxBGPyF/JvHWlY89Uy', 1, '2026-01-05 09:00:00', '2026-11-20 17:30:00', 2),
  (4, 'alejandra.ramirez@mail.com', '$2b$10$vpYlCh/.MaFrnKV1SyOi6.1hTiGPT/sJQiYzWQyq6ZLU.g/eeTy/u', 1, '2026-05-29 20:49:00', '2026-11-23 11:00:00', 1),
  (5, 'andrea.suarez@mail.com', '$2b$10$.ODHHGZuvMDykfushhvtC.jsCCc/crOD.N8SlIZWC4bVhhFS55RrK', 1, '2026-02-12 15:09:00', '2026-11-23 11:00:00', 1),
  (6, 'alejandra.castillo@mail.com', '$2b$10$.Z8Y2gwQ.rcRH.Z64WYGOOeeyfb9oQXLhRziltiBdMXeE3rggeB6y', 1, '2026-03-18 20:01:00', '2026-11-23 11:00:00', 1),
  (7, 'ricardo.yepez@mail.com', '$2b$10$honbNeO8w4OVVh1PjPd1luBe892bCikc2GlN0PxzV/OObe2t0wES6', 1, '2026-05-17 16:44:00', '2026-11-23 11:00:00', 1),
  (8, 'juan.zambrano@mail.com', '$2b$10$Sl2MYylT1Jg/Vfpi3p2lT.oXwPVgdsMx0Vtr0y/RqFrC4V0FfxP4W', 1, '2026-02-15 20:06:00', '2026-10-02 20:06:00', 1),
  (9, 'fernando.paredes@mail.com', '$2b$10$eMDsNujveyAWyK0/LxyiTurHNYZ6u2M4/9zTOSBB63RUiYd.nUq8u', 1, '2026-05-16 11:07:00', '2026-06-12 11:07:00', 1),
  (10, 'valeria.vasquez@mail.com', '$2b$10$62Hd7vHPlH2Mp7sNRPZJuO1N6Nlo9A2643nDw8UnHel5UBQp61nv.', 1, '2026-03-17 14:51:00', '2026-06-06 14:51:00', 1),
  (11, 'paula.paredes@mail.com', '$2b$10$eZlAV9PLJg.wUu9LVMpLSeoBNNwvXkyZjVbbWZunxBdx8594BsKAy', 1, '2026-04-01 11:27:00', '2026-09-25 11:27:00', 1),
  (12, 'javier.proano@mail.com', '$2b$10$V4D6Z39pnqYjKh.bU1EM2uer8abUjrcjkhqR5OREjM1a3LSaWr91G', 1, '2026-02-26 14:34:00', '2026-10-01 14:34:00', 1),
  (13, 'veronica.paredes@mail.com', '$2b$10$hGDoyKpyDaaVL5Dd7F7BSeWD2ltCFJZS9xKFc9qh2CE4R3B1sMUUa', 1, '2026-07-12 15:41:00', '2026-11-23 11:00:00', 1),
  (14, 'juan.salazar@mail.com', '$2b$10$gWr15ZHiBIFTG9sjH6W4KurkVudux8PldXOEifuSNqdUK8Ga.e4/a', 1, '2026-01-21 20:16:00', '2026-03-16 20:16:00', 1),
  (15, 'gabriel.jaramillo@mail.com', '$2b$10$/zX0A.piEIXGXm5Mk/o0ZOOhVboMDSkplnS6BwPswj6X3fiC1DPY6', 1, '2026-01-16 08:19:00', '2026-03-24 08:19:00', 1),
  (16, 'monica.ortiz@mail.com', '$2b$10$SvG1uuSPa/iXkbHrkzCCmel5PuxEgSUDmdpIUcS.jYmCoL.6yMRnG', 1, '2026-01-12 19:27:00', '2026-01-29 19:27:00', 1),
  (17, 'esteban.flores@mail.com', '$2b$10$XBmppfesCOkCVYNmD7ny1uKT3T5dVpW2p3E6IxL5Btf0QS0pnPj0G', 1, '2026-04-12 18:19:00', '2026-05-01 18:19:00', 1),
  (18, 'domenica.yepez@mail.com', '$2b$10$hRMWCKG0b5WzjSfwMn/8t.LCSVRw4AJ5r3YziAzJ9iubz/TAcFANm', 1, '2026-03-23 14:16:00', '2026-09-05 14:16:00', 1),
  (19, 'andres.villacis@mail.com', '$2b$10$AquzGjb.o2hbs5mFfi18u.a5eRSuAlsOPXVzKQglz80rluctgJb1C', 1, '2026-07-10 11:35:00', '2026-11-23 11:00:00', 1),
  (20, 'veronica.rivadeneira@mail.com', '$2b$10$dBcpNbeYoCcDdZ7rAQhZVupZCGPEW4vlO2NennGuKXREiiPV47IFe', 0, '2026-02-23 19:16:00', '2026-05-09 19:16:00', 1),
  (21, 'gabriel.ramirez@mail.com', '$2b$10$NmdLHJbGmHu4eYIPs8eZg.DQpnWD94GxuRrSiiFgwgUaX.bWyKXXe', 1, '2026-01-10 17:42:00', '2026-04-22 17:42:00', 1),
  (22, 'domenica.flores@mail.com', '$2b$10$m7TKjpXiujZTcR8gthi11.ynbs1CjKMf42LwASmiiEZvSvcEn67.2', 1, '2026-06-13 16:42:00', '2026-06-19 16:42:00', 1),
  (23, 'carolina.naranjo@mail.com', '$2b$10$5BBpHibDT9THwEBPVNSPVufvsaD/yHf3NEss/3pjSUxnGW6LEOsgq', 1, '2026-03-26 11:53:00', '2026-09-30 11:53:00', 1),
  (24, 'marco.mera@mail.com', '$2b$10$nfGrkfz18v/0QrlOzZ6vTeVu9dT0RyWm/jN/SQ/mKLxyp/8l3wPle', 1, '2026-05-07 13:26:00', '2026-11-23 11:00:00', 1),
  (25, 'maria.herrera@mail.com', '$2b$10$bNEbPYIf7h5LbNatAs47HOxwyPIliiwAKyqziDD0qMs.JKVyM1Ndu', 1, '2026-04-09 14:01:00', '2026-11-23 11:00:00', 1),
  (26, 'gabriel.andrade@mail.com', '$2b$10$QHcbWAT6ATnG1Dyg3Gd8WeV7kOBj4Lit01RxuyZjNmUj1WSrqVawm', 1, '2026-05-26 20:30:00', '2026-11-23 11:00:00', 1),
  (27, 'diego.salazar@mail.com', '$2b$10$/Bg6GUNZAYyK/z.toF.dJOPowMRPI4Hf.dufR0r1LFQm41TLlNjlm', 1, '2026-01-31 18:10:00', '2026-07-13 18:10:00', 1),
  (28, 'sebastian.herrera@mail.com', '$2b$10$ct.DGJDtFF87yNmoxzRsWue1E4jfiPEA1Fe74TPIOk.lQProQpiRW', 1, '2026-02-06 13:53:00', '2026-06-19 13:53:00', 1),
  (29, 'nicolas.leon@mail.com', '$2b$10$dNZOfdlHP/TSGP4t1pVZ5OzOswN0nFnVUEf1.YCkyG/4J1UR2oJ.K', 1, '2026-07-30 17:05:00', '2026-11-23 11:00:00', 1),
  (30, 'nicolas.villacis@mail.com', '$2b$10$YsMFROWjNlNRkmJYhLOsUe8hXKPmQQIj/cJ7wERHvuJ89MCsJOBBa', 1, '2026-03-17 16:08:00', '2026-11-23 11:00:00', 1),
  (31, 'domenica.zambrano@mail.com', '$2b$10$OX4rQDJH0aMT/D6xuY3ZieB5MroDHst66G1yE.scu6tMjszYJoNYe', 1, '2026-05-14 10:08:00', '2026-10-02 10:08:00', 1),
  (32, 'alejandra.moreno@mail.com', '$2b$10$RxshCCL4z9TlsauEMsqiYOYx3ygrNSX77Lv3z/EtLuya33zdEoLM2', 1, '2026-01-09 08:03:00', '2026-03-03 08:03:00', 1),
  (33, 'gabriel.herrera@mail.com', '$2b$10$RZjsLJDRf979l5ya0n4PWegiqfL2qe4A448JoIaeW.IkPO37wso/.', 1, '2026-04-28 15:54:00', '2026-11-04 15:54:00', 1),
  (34, 'felipe.zambrano@mail.com', '$2b$10$va1c5Xlm7cneVvex7Fyas.B8uTVfQomeJ1Sr9/kb6F59.pwZfhaSW', 1, '2026-03-24 10:41:00', '2026-08-13 10:41:00', 1),
  (35, 'daniel.herrera@mail.com', '$2b$10$NebLUiJZKUKHUTOM5AV6lueroJx2Qtx7RKTAmhZJKcXm9gHAqULqa', 1, '2026-05-06 18:05:00', '2026-11-23 11:00:00', 1),
  (36, 'ricardo.torres@mail.com', '$2b$10$D6eC8aLm3odHHpeh1gjb1eo5jpVxiRHa8Cq26ZkWWt6qW7mjGXGxa', 1, '2026-01-24 13:08:00', '2026-02-11 13:08:00', 1),
  (37, 'marco.zambrano@mail.com', '$2b$10$ksbr9C8rcAUuJgDmtEAAAeMb1YI0Ow5PqGZLqu5/z0cJgOOz2iE6G', 1, '2026-02-04 13:26:00', '2026-03-02 13:26:00', 1),
  (38, 'isabel.naranjo@mail.com', '$2b$10$d1SsrInDNsTLd4hOZ4C7quhqcPy8HIRVPox1hp51JBtpcC0pSLX/a', 1, '2026-02-08 14:55:00', '2026-02-26 14:55:00', 1),
  (39, 'fernanda.castillo@mail.com', '$2b$10$9/SgmVhfw/HnI2eWVkDi3eMOXMTnh1kJn0PH83KWxa9zcSFLce38W', 1, '2026-02-07 20:10:00', '2026-11-07 20:10:00', 1),
  (40, 'ricardo.mejia@mail.com', '$2b$10$y./jZsQJLPUz/n69UT0jou7WgBcYYEpejJKp4IZJeBqVjI0aXtavW', 1, '2026-01-26 09:17:00', '2026-05-15 09:17:00', 1),
  (41, 'camila.salazar@mail.com', '$2b$10$b7DQL08vEUqByl0lpwj.u.OBWgDAO8QunmLeWrVUfx2Jq0QDBBmlS', 1, '2026-01-06 14:35:00', '2026-02-25 14:35:00', 1),
  (42, 'gabriel.paredes@mail.com', '$2b$10$N6PeySnUJaBhICbJ.U.nq.KbMHlnoyCrBoYBAyEGfWLnBvtJtWOHS', 1, '2026-05-23 15:55:00', '2026-08-12 15:55:00', 1),
  (43, 'diego.cardenas@mail.com', '$2b$10$pkvG6Wxd.GYSqBp5.wdMH.xrkcqq6aeeBM8auGlkdkrdMmpe0Re0.', 1, '2026-04-02 17:43:00', '2026-11-23 11:00:00', 1),
  (44, 'gabriela.vasquez@mail.com', '$2b$10$RXhnjXdYAhkQc5Ik1HAke.9YOHYDKsQu5vJ8u0EbbExDU7R8TOpHq', 1, '2026-03-21 10:26:00', '2026-08-02 10:26:00', 1),
  (45, 'carolina.ponce@mail.com', '$2b$10$U2Hbk8wDi7ekQWzaW/kXneb.oxs4SjkqNknsZY9.PHwRWGP4JeHPa', 1, '2026-03-01 12:55:00', '2026-08-13 12:55:00', 1),
  (46, 'fernanda.espinosa@mail.com', '$2b$10$uDCNBNV0Ssq0T26cqaXV/.pQnsRcpm7ZS4EyZMdKI5ElIcO0ZEqS2', 1, '2026-06-22 16:24:00', '2026-11-08 16:24:00', 1),
  (47, 'ricardo.naranjo@mail.com', '$2b$10$gj8xpVJijAGtDs5ViH7Ceem2jUmIptuVOJO66F5wG6oC6hoNn4RrG', 0, '2026-02-18 12:53:00', '2026-09-22 12:53:00', 1),
  (48, 'alejandra.ortiz@mail.com', '$2b$10$swi60jON6WL12X1a9L0uN.Y2MGkbNyow09rdFdyDQv7bFNQq6V/Rq', 1, '2026-06-05 08:06:00', '2026-10-08 08:06:00', 1),
  (49, 'daniela.chavez@mail.com', '$2b$10$BoD6O1za.IyThr17bFXvsOWr4xw2ILi.kcT/hSPboM7zJo.wZjtf.', 1, '2026-03-02 13:19:00', '2026-03-08 13:19:00', 1),
  (50, 'esteban.cevallos@mail.com', '$2b$10$t.RAORwZJXIiXwxZ6jNyRusgg9MGNt2ChqaC3.dwUu3WBsCp9mosy', 1, '2026-05-05 10:05:00', '2026-05-20 10:05:00', 1);
INSERT INTO usuario (id_usuario, email_usr, password_usr, activo, fecha_registro, ultimo_acceso, rol_id_rol) VALUES
  (51, 'carolina.jaramillo@mail.com', '$2b$10$3FOrlU.wT9TwNeQKzC.12u8WJ0f2t0MSpBHTbgQSFWNVWv9JvycIu', 1, '2026-06-03 17:38:00', '2026-11-12 17:38:00', 1),
  (52, 'karla.ponce@mail.com', '$2b$10$XjA/QdxT/ZGaQB7B3pAR8ODc1WiMqZotzdboVqjpFB6I.QUfkCpG2', 1, '2026-02-06 16:39:00', '2026-06-19 16:39:00', 1),
  (53, 'karla.herrera@mail.com', '$2b$10$cr1BvqO7Lddt3elDuoVy5.DxFhqliGy20kg.R.JScu96ST9oBpHGe', 1, '2026-03-01 14:39:00', '2026-10-28 14:39:00', 1),
  (54, 'andrea.castillo@mail.com', '$2b$10$CG5l1uPogj756.1WRR5XpuuWBdKZch0QKAMlYIqmDMEaxIHdXajuW', 1, '2026-01-07 19:18:00', '2026-10-15 19:18:00', 1),
  (55, 'gabriela.benitez@mail.com', '$2b$10$z/hAkONXv1nkWLQZu1jnTeDyxF9cZe41HI5G/th3sxx88qmUcE2Yu', 1, '2026-04-09 08:18:00', '2026-06-17 08:18:00', 1),
  (56, 'andres.aguirre@mail.com', '$2b$10$9oHfY85SEzCWrv33Wf.5q..I/nrtH45lRcqWty44Sw0uWUf6zPej.', 1, '2026-02-14 12:40:00', '2026-11-20 12:40:00', 1),
  (57, 'esteban.castillo@mail.com', '$2b$10$0udZ6DqbFarXY08y69Qfe.5j4XDSvmWz2ZgNMUOqlFpseCxn.1P7y', 1, '2026-01-31 10:48:00', '2026-07-06 10:48:00', 1),
  (58, 'javier.mera@mail.com', '$2b$10$M9jHUERKVrdCXjODgTaNJO8LVvYDIXe4CWhOakJdkFQiha2Gr3ao2', 1, '2026-04-21 15:35:00', '2026-10-21 15:35:00', 1),
  (59, 'gabriela.moreno@mail.com', '$2b$10$ZFNaS7W6BVRCAWqvdV.39uhfFTq8IE4eJpMBahWt1AQkozgrzIkCy', 1, '2026-08-07 13:54:00', '2026-11-23 11:00:00', 1),
  (60, 'natalia.cevallos@mail.com', '$2b$10$IBcNicRPYqOBCFfb2yz9mefTaCEBBcTrSZC5gSe5acRHJ5JuUyVXC', 1, '2026-05-06 09:56:00', '2026-08-22 09:56:00', 1),
  (61, 'sofia.salazar@mail.com', '$2b$10$qrhiwita4sTIkPdtyZN6k.UIyAOqYV.4K.LoBPvIyoxsG6oI2s2o2', 1, '2026-01-12 18:21:00', '2026-07-21 18:21:00', 1),
  (62, 'karla.benitez@mail.com', '$2b$10$Zk.Qz/oHx44a.7jet/xmCuL/nzMhyoK8ovlEmpHlzzUgmbQr9uugW', 1, '2026-01-19 14:14:00', '2026-05-10 14:14:00', 1),
  (63, 'karla.leon@mail.com', '$2b$10$3jzPjfo0S1TMN0KKB627cuDFmtYLTNVAt0N4e8x.Zfc8AlkGCMb2u', 1, '2026-01-30 14:24:00', '2026-08-11 14:24:00', 1);

-- plan_id_plan coincide con el saldo de puntos de movimiento_puntos
INSERT INTO miembro (id_miembro, cedula_miembro, nombre_miembro, apellido_miembro, telefono_miembro, fecha_nacimiento, talla, usuario_id_usuario, plan_id_plan) VALUES
  (1, '0919986984', 'Alejandra', 'Ramírez', '0991141707', '2000-04-01', 'M', 4, 1),
  (2, '0938151883', 'Andrea', 'Suárez', '0955761698', '1991-01-28', 'L', 5, 3),
  (3, '1136846977', 'Alejandra', 'Castillo', '0908196727', '1986-03-27', 'M', 6, 3),
  (4, '1058486489', 'Ricardo', 'Yépez', '0944002978', '1997-07-07', 'L', 7, 2),
  (5, '1038768048', 'Juan', 'Zambrano', '0926714751', '2004-05-15', 'M', 8, 2),
  (6, '0100798198', 'Fernando', 'Paredes', '0952059972', '1989-11-25', 'XL', 9, 1),
  (7, '1321622944', 'Valeria', 'Vásquez', '0901610550', '2005-04-13', 'XS', 10, 2),
  (8, '0907799225', 'Paula', 'Paredes', '0918603208', '2001-10-08', 'XS', 11, 1),
  (9, '0118382225', 'Javier', 'Proaño', '0925247764', '1977-07-10', 'L', 12, 2),
  (10, '0948413307', 'Verónica', 'Paredes', '0920525898', '1998-09-26', 'M', 13, 1),
  (11, '1153949480', 'Juan', 'Salazar', '0905218549', '1999-03-04', 'S', 14, 2),
  (12, '1700646001', 'Gabriel', 'Jaramillo', '0995579906', '1978-11-18', 'M', 15, 2),
  (13, '0955846456', 'Mónica', 'Ortiz', '0941465908', '1990-12-11', 'M', 16, 1),
  (14, '1101028593', 'Esteban', 'Flores', '0956663632', '1999-10-05', 'S', 17, 2),
  (15, '1334230040', 'Doménica', 'Yépez', '0912808458', '1980-11-19', 'M', 18, 1),
  (16, '1730382650', 'Andrés', 'Villacís', '0957787943', '1993-04-12', 'S', 19, 2),
  (17, '0128602141', 'Verónica', 'Rivadeneira', '0939490668', '1978-01-18', 'XL', 20, 3),
  (18, '0902658442', 'Gabriel', 'Ramírez', '0984526309', '1982-05-10', 'L', 21, 3),
  (19, '1302582208', 'Doménica', 'Flores', '0943829932', '1995-02-12', 'S', 22, 2),
  (20, '1744157718', 'Carolina', 'Naranjo', '0911174432', '2001-10-12', 'M', 23, 2),
  (21, '1035237351', 'Marco', 'Mera', '0992645154', '1985-03-15', 'L', 24, 2),
  (22, '0918144973', 'María', 'Herrera', '0951788365', '1993-11-14', 'M', 25, 1),
  (23, '1744259969', 'Gabriel', 'Andrade', '0931450378', '1993-01-02', 'M', 26, 2),
  (24, '1740125370', 'Diego', 'Salazar', '0989821046', '1977-10-14', 'XS', 27, 1),
  (25, '1055555971', 'Sebastián', 'Herrera', '0920754735', '1974-11-16', 'M', 28, 2),
  (26, '1740618846', 'Nicolás', 'León', '0975552182', '2005-10-11', 'M', 29, 1),
  (27, '0943073361', 'Nicolás', 'Villacís', '0972855689', '1985-05-25', 'XL', 30, 2),
  (28, '1752290047', 'Doménica', 'Zambrano', '0922022697', '1994-03-15', 'XL', 31, 1),
  (29, '1307625283', 'Alejandra', 'Moreno', '0945028316', '1994-10-28', 'L', 32, 2),
  (30, '1757352867', 'Gabriel', 'Herrera', '0978971331', '1985-05-21', 'S', 33, 2),
  (31, '1702363605', 'Felipe', 'Zambrano', '0960787457', '1990-12-12', 'S', 34, 2),
  (32, '0936990852', 'Daniel', 'Herrera', '0988144019', '2001-06-18', 'XS', 35, 1),
  (33, '0939797809', 'Ricardo', 'Torres', '0928400198', '1978-07-03', 'S', 36, 3),
  (34, '1727357368', 'Marco', 'Zambrano', '0927319796', '2003-04-20', 'L', 37, 3),
  (35, '0147243851', 'Isabel', 'Naranjo', '0982819539', '1994-10-28', 'S', 38, 2),
  (36, '0906603303', 'Fernanda', 'Castillo', '0942038178', '1989-06-03', 'XS', 39, 2),
  (37, '1350370415', 'Ricardo', 'Mejía', '0907418288', '1972-05-20', 'XL', 40, 2),
  (38, '0918671306', 'Camila', 'Salazar', '0922328385', '2000-11-20', 'L', 41, 2),
  (39, '0905129839', 'Gabriel', 'Paredes', '0981206176', '1992-03-16', 'M', 42, 2),
  (40, '1104316342', 'Diego', 'Cárdenas', '0980052791', '1983-05-24', 'M', 43, 2),
  (41, '1357112091', 'Gabriela', 'Vásquez', '0942607911', '1973-08-20', 'M', 44, 2),
  (42, '1827744796', 'Carolina', 'Ponce', '0980334635', '1982-02-20', 'S', 45, 3),
  (43, '1128639844', 'Fernanda', 'Espinosa', '0928409342', '1994-08-08', 'L', 46, 2),
  (44, '1050940988', 'Ricardo', 'Naranjo', '0988498556', '1986-12-21', 'XL', 47, 1),
  (45, '1845389657', 'Alejandra', 'Ortiz', '0996726835', '1985-03-16', 'XS', 48, 2),
  (46, '1731795819', 'Daniela', 'Chávez', '0952761138', '1978-02-25', 'L', 49, 2),
  (47, '0912771862', 'Esteban', 'Cevallos', '0977077510', '2001-07-03', 'L', 50, 2),
  (48, '1343615207', 'Carolina', 'Jaramillo', '0913516199', '1988-07-26', 'M', 51, 1),
  (49, '1123982868', 'Karla', 'Ponce', '0964397258', '2005-08-10', 'M', 52, 2),
  (50, '0119955151', 'Karla', 'Herrera', '0956795965', '1996-11-04', 'XS', 53, 3);
INSERT INTO miembro (id_miembro, cedula_miembro, nombre_miembro, apellido_miembro, telefono_miembro, fecha_nacimiento, talla, usuario_id_usuario, plan_id_plan) VALUES
  (51, '1730567094', 'Andrea', 'Castillo', '0956464403', '1975-02-25', 'M', 54, 1),
  (52, '0948719885', 'Gabriela', 'Benítez', '0911119602', '1978-07-08', 'L', 55, 2),
  (53, '1735873067', 'Andrés', 'Aguirre', '0901796772', '1982-10-13', 'XS', 56, 2),
  (54, '1733478927', 'Esteban', 'Castillo', '0976156105', '1973-02-07', 'S', 57, 2),
  (55, '1704881810', 'Javier', 'Mera', '0938416497', '1980-03-05', 'M', 58, 2),
  (56, '1009294800', 'Gabriela', 'Moreno', '0904247613', '1989-08-21', 'M', 59, 1),
  (57, '1024420141', 'Natalia', 'Cevallos', '0905305147', '1984-09-01', 'XL', 60, 2),
  (58, '1110597760', 'Sofía', 'Salazar', '0988568106', '1984-09-09', 'L', 61, 2),
  (59, '1017615145', 'Karla', 'Benítez', '0901087526', '1989-04-15', 'S', 62, 3),
  (60, '1726466863', 'Karla', 'León', '0999745358', '1985-10-18', 'S', 63, 3);

-- ------------------------------------------------ eventos y retos
INSERT INTO evento (id_evento, nombre_evento, descripcion, fecha_evento, lugar_evento, cupo_evento, puntos, estado_evento, usuario_id_usuario) VALUES
  (1, 'Carrera KAO 5K de verano', 'Evento deportivo organizado por KAO. Suma 200 puntos a los asistentes.', '2026-02-15 07:00:00', 'Malecón 2000, Guayaquil', 120, 200, 'FINALIZADO', 2),
  (2, 'Clase masiva de crossfit', 'Evento deportivo organizado por KAO. Suma 150 puntos a los asistentes.', '2026-03-08 09:00:00', 'Parque Samanes, Guayaquil', 60, 150, 'FINALIZADO', 1),
  (3, 'Ciclopaseo nocturno', 'Evento deportivo organizado por KAO. Suma 180 puntos a los asistentes.', '2026-04-11 19:00:00', 'Cotopaxi, Área de Recreación El Boliche', 80, 180, 'FINALIZADO', 1),
  (4, 'Yoga al amanecer', 'Evento deportivo organizado por KAO. Suma 120 puntos a los asistentes.', '2026-05-03 06:30:00', 'Malecón 2000, Guayaquil', 40, 120, 'FINALIZADO', 1),
  (5, 'Carrera KAO 10K', 'Evento deportivo organizado por KAO. Suma 300 puntos a los asistentes.', '2026-06-14 07:00:00', 'Estadio Atahualpa, Quito', 150, 300, 'FINALIZADO', 2),
  (6, 'Trail Cotopaxi 15K', 'Evento deportivo organizado por KAO. Suma 400 puntos a los asistentes.', '2026-07-19 06:00:00', 'Cotopaxi, Área de Recreación El Boliche', 50, 400, 'FINALIZADO', 2),
  (7, 'Bootcamp funcional', 'Evento deportivo organizado por KAO. Suma 200 puntos a los asistentes.', '2026-08-09 08:00:00', 'Cotopaxi, Área de Recreación El Boliche', 45, 200, 'FINALIZADO', 1),
  (8, 'Media maratón KAO 21K', 'Evento deportivo organizado por KAO. Suma 450 puntos a los asistentes.', '2026-09-13 06:00:00', 'Parque El Paraíso, Cuenca', 100, 450, 'FINALIZADO', 2),
  (9, 'Spinning solidario', 'Evento deportivo organizado por KAO. Suma 180 puntos a los asistentes.', '2026-10-04 10:00:00', 'Parque Metropolitano, Quito', 35, 180, 'FINALIZADO', 1),
  (10, 'Carrera nocturna 8K', 'Evento deportivo organizado por KAO. Suma 250 puntos a los asistentes.', '2026-10-31 19:30:00', 'Parque El Paraíso, Cuenca', 90, 250, 'CANCELADO', 2),
  (11, 'Caminata familiar', 'Evento deportivo organizado por KAO. Suma 150 puntos a los asistentes.', '2026-11-15 08:00:00', 'Estadio Atahualpa, Quito', 70, 150, 'FINALIZADO', 1),
  (12, 'Carrera navideña KAO 5K', 'Evento deportivo organizado por KAO. Suma 250 puntos a los asistentes.', '2026-12-13 07:00:00', 'Parque Bicentenario, Quito', 120, 250, 'PROGRAMADO', 2),
  (13, 'Yoga de fin de año', 'Evento deportivo organizado por KAO. Suma 150 puntos a los asistentes.', '2026-12-20 07:00:00', 'Estadio Atahualpa, Quito', 40, 150, 'PROGRAMADO', 2),
  (14, 'Desafío de año nuevo 10K', 'Evento deportivo organizado por KAO. Suma 300 puntos a los asistentes.', '2027-01-10 07:00:00', 'Parque Metropolitano, Quito', 100, 300, 'PROGRAMADO', 1);

INSERT INTO reto (id_reto, nombre_reto, descripcion_reto, fecha_inicio, fecha_fin, meta_reto, unidad_reto, puntos_reto, usuario_id_usuario) VALUES
  (1, 'Reto 50K de febrero', 'Alcanza 50 km entre las fechas del reto y gana 300 puntos.', '2026-02-01', '2026-02-28', 50, 'km', 300, 2),
  (2, '21 días de entrenamiento', 'Alcanza 21 días entre las fechas del reto y gana 250 puntos.', '2026-03-01', '2026-03-31', 21, 'días', 250, 1),
  (3, 'Reto 100K de abril', 'Alcanza 100 km entre las fechas del reto y gana 500 puntos.', '2026-04-01', '2026-04-30', 100, 'km', 500, 1),
  (4, 'Desafío de sentadillas', 'Alcanza 2000 repeticiones entre las fechas del reto y gana 200 puntos.', '2026-05-01', '2026-05-31', 2000, 'repeticiones', 200, 1),
  (5, 'Reto ciclista 300K', 'Alcanza 300 km entre las fechas del reto y gana 600 puntos.', '2026-06-01', '2026-07-15', 300, 'km', 600, 1),
  (6, '30 días activo', 'Alcanza 30 días entre las fechas del reto y gana 300 puntos.', '2026-08-01', '2026-08-31', 30, 'días', 300, 2),
  (7, 'Reto 100K de septiembre', 'Alcanza 100 km entre las fechas del reto y gana 500 puntos.', '2026-09-01', '2026-09-30', 100, 'km', 500, 2),
  (8, '20 sesiones funcionales', 'Alcanza 20 sesiones entre las fechas del reto y gana 350 puntos.', '2026-10-01', '2026-11-15', 20, 'sesiones', 350, 1),
  (9, 'Reto 75K de noviembre', 'Alcanza 75 km entre las fechas del reto y gana 400 puntos.', '2026-11-01', '2026-11-30', 75, 'km', 400, 2),
  (10, 'Reto de fin de año 30 días', 'Alcanza 30 días entre las fechas del reto y gana 350 puntos.', '2026-12-01', '2026-12-31', 30, 'días', 350, 2);

-- ------------------------------------------------ participación
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (11, 1, '2026-01-26 23:00:00', 1),
  (12, 1, '2026-01-27 00:00:00', 1),
  (13, 1, '2026-02-10 02:00:00', 1),
  (18, 1, '2026-01-27 07:00:00', 0),
  (24, 1, '2026-02-06 04:00:00', 0),
  (25, 1, '2026-02-09 02:00:00', 0),
  (29, 1, '2026-01-31 22:00:00', 1),
  (33, 1, '2026-01-24 15:08:00', 1),
  (34, 1, '2026-02-06 21:00:00', 1),
  (35, 1, '2026-02-09 00:00:00', 1),
  (36, 1, '2026-02-11 21:00:00', 1),
  (37, 1, '2026-02-09 22:00:00', 1),
  (38, 1, '2026-02-10 05:00:00', 1),
  (49, 1, '2026-02-06 18:39:00', 1),
  (51, 1, '2026-01-30 07:00:00', 1),
  (54, 1, '2026-02-09 04:00:00', 1),
  (58, 1, '2026-01-21 22:00:00', 1),
  (59, 1, '2026-02-03 04:00:00', 1),
  (60, 1, '2026-02-09 00:00:00', 1),
  (2, 2, '2026-02-19 23:00:00', 1),
  (5, 2, '2026-02-22 01:00:00', 1),
  (9, 2, '2026-02-26 16:34:00', 1),
  (11, 2, '2026-02-15 03:00:00', 1),
  (12, 2, '2026-02-25 03:00:00', 1),
  (13, 2, '2026-02-25 09:00:00', 0),
  (17, 2, '2026-02-23 21:16:00', 1),
  (18, 2, '2026-02-21 01:00:00', 1),
  (24, 2, '2026-03-02 03:00:00', 1),
  (25, 2, '2026-02-13 09:00:00', 1),
  (29, 2, '2026-02-22 01:00:00', 1),
  (33, 2, '2026-02-22 04:00:00', 1),
  (34, 2, '2026-02-11 05:00:00', 1),
  (35, 2, '2026-02-19 01:00:00', 1),
  (36, 2, '2026-03-04 23:00:00', 0),
  (37, 2, '2026-02-27 00:00:00', 1),
  (38, 2, '2026-03-01 09:00:00', 1),
  (42, 2, '2026-03-01 14:55:00', 1),
  (44, 2, '2026-02-24 06:00:00', 0),
  (46, 2, '2026-03-02 15:19:00', 1),
  (49, 2, '2026-03-03 09:00:00', 1),
  (50, 2, '2026-03-01 16:39:00', 1),
  (51, 2, '2026-02-19 03:00:00', 0),
  (53, 2, '2026-03-06 07:00:00', 0),
  (54, 2, '2026-03-02 07:00:00', 0),
  (58, 2, '2026-02-19 09:00:00', 0),
  (59, 2, '2026-02-14 03:00:00', 0),
  (60, 2, '2026-03-02 00:00:00', 1),
  (2, 3, '2026-03-27 10:00:00', 1),
  (3, 3, '2026-03-27 16:00:00', 1),
  (5, 3, '2026-04-01 16:00:00', 1);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (7, 3, '2026-03-19 14:00:00', 0),
  (8, 3, '2026-04-01 13:27:00', 0),
  (9, 3, '2026-04-06 11:00:00', 1),
  (11, 3, '2026-03-26 14:00:00', 1),
  (12, 3, '2026-03-23 18:00:00', 0),
  (13, 3, '2026-04-05 15:00:00', 0),
  (15, 3, '2026-03-28 15:00:00', 1),
  (17, 3, '2026-04-05 19:00:00', 1),
  (18, 3, '2026-04-01 11:00:00', 1),
  (20, 3, '2026-03-26 13:53:00', 0),
  (24, 3, '2026-04-09 17:00:00', 0),
  (25, 3, '2026-03-20 12:00:00', 1),
  (27, 3, '2026-03-19 12:00:00', 1),
  (29, 3, '2026-03-25 13:00:00', 1),
  (31, 3, '2026-03-25 11:00:00', 1),
  (33, 3, '2026-03-22 10:00:00', 0),
  (34, 3, '2026-03-19 18:00:00', 1),
  (35, 3, '2026-03-26 11:00:00', 0),
  (36, 3, '2026-03-20 14:00:00', 1),
  (37, 3, '2026-03-30 13:00:00', 1),
  (38, 3, '2026-03-17 14:00:00', 1),
  (40, 3, '2026-04-02 19:43:00', 1),
  (41, 3, '2026-03-21 12:26:00', 1),
  (42, 3, '2026-03-18 09:00:00', 1),
  (44, 3, '2026-04-08 11:00:00', 1),
  (46, 3, '2026-03-25 11:00:00', 1),
  (49, 3, '2026-04-07 13:00:00', 0),
  (50, 3, '2026-04-01 15:00:00', 1),
  (51, 3, '2026-03-26 18:00:00', 1),
  (53, 3, '2026-04-01 11:00:00', 0),
  (54, 3, '2026-04-03 13:00:00', 1),
  (58, 3, '2026-04-08 16:00:00', 1),
  (59, 3, '2026-04-07 10:00:00', 1),
  (60, 3, '2026-04-04 17:00:00', 1),
  (2, 4, '2026-04-16 02:30:00', 1),
  (3, 4, '2026-04-28 02:30:00', 1),
  (5, 4, '2026-04-28 05:30:00', 1),
  (8, 4, '2026-04-24 23:30:00', 1),
  (12, 4, '2026-04-17 03:30:00', 1),
  (18, 4, '2026-04-16 02:30:00', 1),
  (20, 4, '2026-04-21 23:30:00', 1),
  (22, 4, '2026-04-24 05:30:00', 1),
  (33, 4, '2026-04-23 01:30:00', 1),
  (35, 4, '2026-04-13 23:30:00', 1),
  (38, 4, '2026-04-24 04:30:00', 1),
  (42, 4, '2026-04-23 02:30:00', 1),
  (49, 4, '2026-05-01 02:30:00', 1),
  (52, 4, '2026-04-29 21:30:00', 1),
  (54, 4, '2026-04-23 04:30:00', 1),
  (58, 4, '2026-04-22 03:30:00', 1);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (60, 4, '2026-04-22 03:30:00', 1),
  (1, 5, '2026-06-10 01:00:00', 1),
  (2, 5, '2026-05-26 06:00:00', 1),
  (3, 5, '2026-06-03 04:00:00', 1),
  (4, 5, '2026-05-31 07:00:00', 1),
  (5, 5, '2026-06-10 05:00:00', 1),
  (6, 5, '2026-05-23 07:00:00', 0),
  (7, 5, '2026-05-31 01:00:00', 1),
  (8, 5, '2026-06-11 21:00:00', 1),
  (9, 5, '2026-06-01 22:00:00', 1),
  (11, 5, '2026-06-05 05:00:00', 1),
  (12, 5, '2026-06-02 07:00:00', 1),
  (13, 5, '2026-05-20 07:00:00', 1),
  (14, 5, '2026-05-30 02:00:00', 1),
  (15, 5, '2026-06-10 05:00:00', 0),
  (17, 5, '2026-05-30 02:00:00', 1),
  (18, 5, '2026-06-03 22:00:00', 1),
  (20, 5, '2026-05-21 21:00:00', 1),
  (21, 5, '2026-06-09 03:00:00', 1),
  (22, 5, '2026-05-21 01:00:00', 0),
  (23, 5, '2026-06-07 07:00:00', 1),
  (24, 5, '2026-06-01 21:00:00', 0),
  (25, 5, '2026-05-26 04:00:00', 1),
  (27, 5, '2026-05-28 06:00:00', 1),
  (28, 5, '2026-05-20 04:00:00', 1),
  (29, 5, '2026-05-25 05:00:00', 1),
  (30, 5, '2026-06-09 07:00:00', 0),
  (31, 5, '2026-06-06 22:00:00', 1),
  (32, 5, '2026-05-24 05:00:00', 0),
  (33, 5, '2026-06-03 05:00:00', 0),
  (34, 5, '2026-06-04 04:00:00', 1),
  (35, 5, '2026-06-05 02:00:00', 0),
  (36, 5, '2026-05-20 00:00:00', 1),
  (37, 5, '2026-06-11 23:00:00', 0),
  (38, 5, '2026-06-05 02:00:00', 1),
  (39, 5, '2026-05-24 22:00:00', 1),
  (40, 5, '2026-05-31 06:00:00', 0),
  (41, 5, '2026-05-21 02:00:00', 1),
  (42, 5, '2026-05-24 02:00:00', 1),
  (44, 5, '2026-06-08 21:00:00', 1),
  (45, 5, '2026-06-10 06:00:00', 1),
  (46, 5, '2026-05-28 05:00:00', 1),
  (47, 5, '2026-06-02 03:00:00', 1),
  (48, 5, '2026-06-03 19:38:00', 0),
  (49, 5, '2026-05-29 05:00:00', 1),
  (50, 5, '2026-05-30 06:00:00', 1),
  (51, 5, '2026-06-06 21:00:00', 1),
  (52, 5, '2026-05-20 06:00:00', 1),
  (53, 5, '2026-05-30 23:00:00', 1),
  (54, 5, '2026-06-01 02:00:00', 1);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (55, 5, '2026-05-21 03:00:00', 1),
  (57, 5, '2026-05-24 02:00:00', 1),
  (58, 5, '2026-05-27 04:00:00', 1),
  (59, 5, '2026-06-11 22:00:00', 1),
  (60, 5, '2026-05-19 22:00:00', 1),
  (2, 6, '2026-07-03 04:00:00', 1),
  (3, 6, '2026-06-24 01:00:00', 1),
  (4, 6, '2026-06-29 02:00:00', 1),
  (5, 6, '2026-07-16 02:00:00', 1),
  (6, 6, '2026-06-29 03:00:00', 1),
  (7, 6, '2026-07-11 05:00:00', 1),
  (9, 6, '2026-07-17 06:00:00', 0),
  (14, 6, '2026-06-24 04:00:00', 1),
  (16, 6, '2026-07-10 13:35:00', 1),
  (17, 6, '2026-06-30 05:00:00', 1),
  (18, 6, '2026-06-28 01:00:00', 1),
  (19, 6, '2026-07-05 06:00:00', 0),
  (21, 6, '2026-07-05 05:00:00', 1),
  (23, 6, '2026-07-08 21:00:00', 1),
  (24, 6, '2026-07-04 20:00:00', 1),
  (30, 6, '2026-06-25 00:00:00', 1),
  (33, 6, '2026-06-24 23:00:00', 1),
  (34, 6, '2026-07-05 20:00:00', 1),
  (35, 6, '2026-06-29 02:00:00', 1),
  (37, 6, '2026-07-10 04:00:00', 1),
  (38, 6, '2026-07-15 23:00:00', 0),
  (39, 6, '2026-07-13 01:00:00', 1),
  (40, 6, '2026-07-07 01:00:00', 0),
  (41, 6, '2026-07-15 21:00:00', 1),
  (42, 6, '2026-06-30 03:00:00', 1),
  (43, 6, '2026-07-11 02:00:00', 1),
  (45, 6, '2026-06-29 03:00:00', 1),
  (47, 6, '2026-06-27 23:00:00', 0),
  (48, 6, '2026-07-15 23:00:00', 1),
  (49, 6, '2026-07-10 21:00:00', 1),
  (50, 6, '2026-07-17 01:00:00', 1),
  (52, 6, '2026-06-24 03:00:00', 1),
  (53, 6, '2026-07-06 21:00:00', 1),
  (55, 6, '2026-06-25 05:00:00', 1),
  (57, 6, '2026-06-24 02:00:00', 0),
  (59, 6, '2026-07-15 23:00:00', 1),
  (60, 6, '2026-07-12 04:00:00', 1),
  (1, 7, '2026-08-01 00:00:00', 1),
  (2, 7, '2026-07-21 06:00:00', 1),
  (3, 7, '2026-07-25 00:00:00', 1),
  (6, 7, '2026-07-21 05:00:00', 1),
  (16, 7, '2026-08-03 01:00:00', 1),
  (18, 7, '2026-07-27 02:00:00', 1),
  (24, 7, '2026-07-17 05:00:00', 0),
  (25, 7, '2026-07-29 23:00:00', 1);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (26, 7, '2026-07-30 19:05:00', 1),
  (27, 7, '2026-08-02 05:00:00', 1),
  (30, 7, '2026-08-02 23:00:00', 1),
  (34, 7, '2026-07-17 07:00:00', 1),
  (38, 7, '2026-07-23 00:00:00', 1),
  (39, 7, '2026-07-23 07:00:00', 0),
  (41, 7, '2026-07-30 06:00:00', 1),
  (42, 7, '2026-08-04 00:00:00', 1),
  (44, 7, '2026-07-23 00:00:00', 1),
  (45, 7, '2026-07-18 06:00:00', 1),
  (46, 7, '2026-07-14 22:00:00', 1),
  (50, 7, '2026-07-22 03:00:00', 1),
  (52, 7, '2026-07-19 03:00:00', 1),
  (53, 7, '2026-07-21 23:00:00', 1),
  (58, 7, '2026-07-16 06:00:00', 1),
  (59, 7, '2026-07-25 23:00:00', 1),
  (60, 7, '2026-08-04 08:00:00', 1),
  (2, 8, '2026-08-26 01:00:00', 1),
  (3, 8, '2026-08-19 22:00:00', 1),
  (4, 8, '2026-08-25 22:00:00', 1),
  (5, 8, '2026-09-07 06:00:00', 0),
  (7, 8, '2026-08-21 02:00:00', 1),
  (8, 8, '2026-08-27 05:00:00', 0),
  (9, 8, '2026-09-08 06:00:00', 1),
  (12, 8, '2026-08-20 04:00:00', 0),
  (16, 8, '2026-09-02 21:00:00', 1),
  (17, 8, '2026-08-28 01:00:00', 1),
  (18, 8, '2026-09-03 04:00:00', 1),
  (19, 8, '2026-09-10 20:00:00', 1),
  (20, 8, '2026-09-02 05:00:00', 1),
  (21, 8, '2026-09-11 02:00:00', 1),
  (23, 8, '2026-08-27 02:00:00', 1),
  (25, 8, '2026-08-20 22:00:00', 1),
  (26, 8, '2026-08-27 05:00:00', 0),
  (27, 8, '2026-08-30 02:00:00', 1),
  (30, 8, '2026-08-26 03:00:00', 1),
  (31, 8, '2026-09-03 01:00:00', 1),
  (35, 8, '2026-08-20 05:00:00', 1),
  (36, 8, '2026-09-04 06:00:00', 1),
  (37, 8, '2026-09-02 02:00:00', 1),
  (38, 8, '2026-09-06 05:00:00', 0),
  (39, 8, '2026-08-26 20:00:00', 1),
  (41, 8, '2026-09-11 01:00:00', 1),
  (42, 8, '2026-08-31 22:00:00', 1),
  (43, 8, '2026-09-11 02:00:00', 1),
  (45, 8, '2026-09-10 02:00:00', 1),
  (46, 8, '2026-08-26 21:00:00', 1),
  (47, 8, '2026-09-09 05:00:00', 1),
  (49, 8, '2026-09-07 20:00:00', 0),
  (52, 8, '2026-08-26 22:00:00', 1);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (53, 8, '2026-08-21 20:00:00', 0),
  (55, 8, '2026-08-21 02:00:00', 1),
  (57, 8, '2026-09-03 06:00:00', 1),
  (58, 8, '2026-08-29 23:00:00', 1),
  (59, 8, '2026-08-20 00:00:00', 0),
  (60, 8, '2026-09-03 05:00:00', 1),
  (2, 9, '2026-09-22 07:00:00', 1),
  (3, 9, '2026-09-27 01:00:00', 1),
  (5, 9, '2026-09-25 06:00:00', 1),
  (6, 9, '2026-09-12 01:00:00', 1),
  (8, 9, '2026-10-02 06:00:00', 1),
  (13, 9, '2026-09-12 09:00:00', 0),
  (16, 9, '2026-09-24 02:00:00', 1),
  (21, 9, '2026-09-30 00:00:00', 1),
  (22, 9, '2026-09-30 05:00:00', 0),
  (23, 9, '2026-09-18 06:00:00', 1),
  (24, 9, '2026-09-16 00:00:00', 1),
  (26, 9, '2026-09-26 08:00:00', 1),
  (27, 9, '2026-09-17 10:00:00', 1),
  (31, 9, '2026-09-16 07:00:00', 1),
  (34, 9, '2026-09-29 01:00:00', 1),
  (35, 9, '2026-09-09 08:00:00', 1),
  (36, 9, '2026-09-30 01:00:00', 1),
  (37, 9, '2026-09-27 06:00:00', 0),
  (39, 9, '2026-09-11 08:00:00', 0),
  (40, 9, '2026-09-13 02:00:00', 1),
  (43, 9, '2026-09-20 00:00:00', 1),
  (46, 9, '2026-09-19 03:00:00', 1),
  (58, 9, '2026-09-12 04:00:00', 1),
  (59, 9, '2026-09-09 03:00:00', 1),
  (1, 10, '2026-10-22 12:30:00', 0),
  (2, 10, '2026-10-14 15:30:00', 0),
  (3, 10, '2026-10-13 14:30:00', 0),
  (4, 10, '2026-10-28 18:30:00', 0),
  (5, 10, '2026-10-24 17:30:00', 0),
  (6, 10, '2026-10-13 17:30:00', 0),
  (7, 10, '2026-10-25 17:30:00', 0),
  (8, 10, '2026-10-13 15:30:00', 0),
  (10, 10, '2026-10-11 11:30:00', 0),
  (11, 10, '2026-10-28 12:30:00', 0),
  (12, 10, '2026-10-08 16:30:00', 0),
  (13, 10, '2026-10-29 15:30:00', 0),
  (14, 10, '2026-10-16 09:30:00', 0),
  (16, 10, '2026-10-19 17:30:00', 0),
  (17, 10, '2026-10-22 10:30:00', 0),
  (18, 10, '2026-10-28 16:30:00', 0),
  (19, 10, '2026-10-19 10:30:00', 0),
  (20, 10, '2026-10-29 11:30:00', 0),
  (21, 10, '2026-10-19 14:30:00', 0),
  (23, 10, '2026-10-08 15:30:00', 0);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (24, 10, '2026-10-15 10:30:00', 0),
  (25, 10, '2026-10-28 11:30:00', 0),
  (26, 10, '2026-10-20 14:30:00', 0),
  (27, 10, '2026-10-21 16:30:00', 0),
  (30, 10, '2026-10-23 11:30:00', 0),
  (33, 10, '2026-10-09 16:30:00', 0),
  (34, 10, '2026-10-10 10:30:00', 0),
  (35, 10, '2026-10-29 11:30:00', 0),
  (36, 10, '2026-10-20 18:30:00', 0),
  (38, 10, '2026-10-16 15:30:00', 0),
  (39, 10, '2026-10-20 18:30:00', 0),
  (40, 10, '2026-10-07 16:30:00', 0),
  (41, 10, '2026-10-24 19:30:00', 0),
  (42, 10, '2026-10-15 13:30:00', 0),
  (43, 10, '2026-10-18 09:30:00', 0),
  (44, 10, '2026-10-22 13:30:00', 0),
  (45, 10, '2026-10-21 13:30:00', 0),
  (46, 10, '2026-10-28 15:30:00', 0),
  (47, 10, '2026-10-13 11:30:00', 0),
  (48, 10, '2026-10-11 13:30:00', 0),
  (49, 10, '2026-10-27 12:30:00', 0),
  (50, 10, '2026-10-12 15:30:00', 0),
  (51, 10, '2026-10-28 15:30:00', 0),
  (52, 10, '2026-10-27 10:30:00', 0),
  (55, 10, '2026-10-20 13:30:00', 0),
  (57, 10, '2026-10-28 13:30:00', 0),
  (58, 10, '2026-10-18 15:30:00', 0),
  (59, 10, '2026-10-25 13:30:00', 0),
  (60, 10, '2026-10-13 18:30:00', 0),
  (1, 11, '2026-11-12 01:00:00', 0),
  (2, 11, '2026-10-21 07:00:00', 1),
  (3, 11, '2026-11-04 06:00:00', 1),
  (5, 11, '2026-10-29 22:00:00', 0),
  (6, 11, '2026-10-26 04:00:00', 1),
  (7, 11, '2026-11-01 03:00:00', 1),
  (9, 11, '2026-11-09 00:00:00', 1),
  (11, 11, '2026-11-05 01:00:00', 1),
  (12, 11, '2026-10-23 02:00:00', 1),
  (13, 11, '2026-10-30 02:00:00', 0),
  (14, 11, '2026-11-05 04:00:00', 1),
  (16, 11, '2026-11-10 08:00:00', 1),
  (18, 11, '2026-11-06 23:00:00', 0),
  (19, 11, '2026-11-01 22:00:00', 1),
  (20, 11, '2026-10-24 00:00:00', 1),
  (21, 11, '2026-10-31 05:00:00', 0),
  (22, 11, '2026-11-04 04:00:00', 1),
  (23, 11, '2026-11-05 05:00:00', 1),
  (25, 11, '2026-11-07 23:00:00', 1),
  (27, 11, '2026-11-06 08:00:00', 1),
  (29, 11, '2026-11-04 23:00:00', 0);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (30, 11, '2026-11-04 07:00:00', 0),
  (32, 11, '2026-10-29 05:00:00', 0),
  (33, 11, '2026-11-02 01:00:00', 1),
  (35, 11, '2026-10-23 06:00:00', 1),
  (36, 11, '2026-10-29 07:00:00', 1),
  (37, 11, '2026-10-24 05:00:00', 1),
  (38, 11, '2026-11-08 01:00:00', 1),
  (40, 11, '2026-11-07 08:00:00', 1),
  (41, 11, '2026-11-04 02:00:00', 1),
  (42, 11, '2026-11-11 00:00:00', 1),
  (43, 11, '2026-10-25 04:00:00', 1),
  (45, 11, '2026-11-02 05:00:00', 1),
  (46, 11, '2026-10-31 05:00:00', 1),
  (47, 11, '2026-10-26 06:00:00', 1),
  (49, 11, '2026-11-12 00:00:00', 1),
  (50, 11, '2026-11-01 06:00:00', 1),
  (52, 11, '2026-10-23 03:00:00', 1),
  (54, 11, '2026-10-29 01:00:00', 1),
  (55, 11, '2026-11-08 22:00:00', 1),
  (57, 11, '2026-10-21 04:00:00', 1),
  (58, 11, '2026-11-09 06:00:00', 0),
  (59, 11, '2026-11-12 06:00:00', 1),
  (60, 11, '2026-10-25 00:00:00', 1),
  (5, 12, '2026-11-19 21:00:00', 0),
  (7, 12, '2026-11-24 03:00:00', 0),
  (8, 12, '2026-12-06 03:00:00', 0),
  (11, 12, '2026-11-23 06:00:00', 0),
  (14, 12, '2026-11-30 23:00:00', 0),
  (16, 12, '2026-11-25 06:00:00', 0),
  (18, 12, '2026-11-17 23:00:00', 0),
  (21, 12, '2026-12-08 22:00:00', 0),
  (24, 12, '2026-12-11 01:00:00', 0),
  (25, 12, '2026-12-03 21:00:00', 0),
  (26, 12, '2026-11-25 21:00:00', 0),
  (33, 12, '2026-11-26 06:00:00', 0),
  (34, 12, '2026-12-09 00:00:00', 0),
  (35, 12, '2026-12-06 22:00:00', 0),
  (37, 12, '2026-11-18 21:00:00', 0),
  (41, 12, '2026-12-02 05:00:00', 0),
  (42, 12, '2026-11-30 01:00:00', 0),
  (47, 12, '2026-12-02 22:00:00', 0),
  (48, 12, '2026-12-04 04:00:00', 0),
  (49, 12, '2026-11-30 03:00:00', 0),
  (50, 12, '2026-11-30 02:00:00', 0),
  (52, 12, '2026-11-21 01:00:00', 0),
  (53, 12, '2026-12-06 07:00:00', 0),
  (54, 12, '2026-11-27 04:00:00', 0),
  (58, 12, '2026-12-05 00:00:00', 0),
  (59, 12, '2026-12-03 02:00:00', 0),
  (2, 13, '2026-12-16 02:00:00', 0);
INSERT INTO inscripcion_evento (miembro_id_miembro, evento_id_evento, fecha_inscripcion, asistio) VALUES
  (8, 13, '2026-12-09 00:00:00', 0),
  (11, 13, '2026-12-02 02:00:00', 0),
  (12, 13, '2026-12-17 03:00:00', 0),
  (15, 13, '2026-12-13 06:00:00', 0),
  (16, 13, '2026-12-18 04:00:00', 0),
  (19, 13, '2026-12-04 00:00:00', 0),
  (20, 13, '2026-12-02 02:00:00', 0),
  (21, 13, '2026-11-30 00:00:00', 0),
  (26, 13, '2026-12-10 22:00:00', 0),
  (33, 13, '2026-11-26 05:00:00', 0),
  (35, 13, '2026-11-25 00:00:00', 0),
  (36, 13, '2026-12-16 07:00:00', 0),
  (40, 13, '2026-12-16 21:00:00', 0),
  (43, 13, '2026-12-14 21:00:00', 0),
  (49, 13, '2026-12-04 06:00:00', 0),
  (52, 13, '2026-12-07 23:00:00', 0),
  (53, 13, '2026-12-08 21:00:00', 0),
  (54, 13, '2026-12-04 23:00:00', 0),
  (55, 13, '2026-11-26 04:00:00', 0),
  (57, 13, '2026-12-06 21:00:00', 0),
  (58, 13, '2026-12-17 03:00:00', 0),
  (59, 13, '2026-12-17 21:00:00', 0),
  (60, 13, '2026-12-05 06:00:00', 0),
  (1, 14, '2027-01-08 05:00:00', 0),
  (2, 14, '2026-12-22 02:00:00', 0),
  (3, 14, '2026-12-18 21:00:00', 0),
  (5, 14, '2027-01-04 03:00:00', 0),
  (12, 14, '2026-12-16 06:00:00', 0),
  (14, 14, '2027-01-02 05:00:00', 0),
  (16, 14, '2026-12-30 23:00:00', 0),
  (17, 14, '2027-01-02 03:00:00', 0),
  (18, 14, '2027-01-06 21:00:00', 0),
  (22, 14, '2026-12-24 23:00:00', 0),
  (23, 14, '2027-01-02 03:00:00', 0),
  (25, 14, '2027-01-04 03:00:00', 0),
  (26, 14, '2027-01-05 02:00:00', 0),
  (30, 14, '2026-12-31 01:00:00', 0),
  (32, 14, '2026-12-23 05:00:00', 0),
  (33, 14, '2026-12-24 23:00:00', 0),
  (34, 14, '2026-12-18 05:00:00', 0),
  (35, 14, '2026-12-28 02:00:00', 0),
  (39, 14, '2026-12-30 07:00:00', 0),
  (43, 14, '2026-12-28 04:00:00', 0),
  (45, 14, '2026-12-25 04:00:00', 0),
  (46, 14, '2026-12-24 03:00:00', 0),
  (48, 14, '2027-01-07 21:00:00', 0),
  (52, 14, '2027-01-08 05:00:00', 0),
  (55, 14, '2026-12-30 07:00:00', 0),
  (60, 14, '2026-12-20 03:00:00', 0);

INSERT INTO participacion_reto (miembro_id_miembro, reto_id_reto, progreso, completado, fecha_completado) VALUES
  (11, 1, 15.78, 0, NULL),
  (12, 1, 50.0, 1, '2026-02-28 21:47:49'),
  (13, 1, 21.21, 0, NULL),
  (18, 1, 50.0, 1, '2026-02-25 06:23:43'),
  (24, 1, 47.12, 0, NULL),
  (29, 1, 18.81, 0, NULL),
  (33, 1, 50.0, 1, '2026-02-19 08:15:19'),
  (34, 1, 50.0, 1, '2026-02-19 09:14:49'),
  (37, 1, 24.52, 0, NULL),
  (38, 1, 32.01, 0, NULL),
  (51, 1, 50.0, 1, '2026-02-23 16:36:24'),
  (54, 1, 50.0, 1, '2026-02-19 15:28:11'),
  (58, 1, 50.0, 1, '2026-02-25 15:31:45'),
  (59, 1, 50.0, 1, '2026-02-24 16:05:23'),
  (60, 1, 30.13, 0, NULL),
  (2, 2, 21.0, 1, '2026-03-25 06:50:30'),
  (5, 2, 21.0, 1, '2026-03-31 19:32:45'),
  (9, 2, 11.0, 0, NULL),
  (25, 2, 21.0, 1, '2026-03-25 18:01:40'),
  (29, 2, 21.0, 1, '2026-03-23 01:25:53'),
  (33, 2, 21.0, 1, '2026-03-30 17:22:21'),
  (34, 2, 10.0, 0, NULL),
  (35, 2, 21.0, 1, '2026-03-25 00:18:17'),
  (36, 2, 21.0, 1, '2026-03-23 23:19:06'),
  (42, 2, 21.0, 1, '2026-03-21 05:43:37'),
  (49, 2, 18.0, 0, NULL),
  (50, 2, 21.0, 1, '2026-03-21 20:45:16'),
  (58, 2, 21.0, 1, '2026-03-30 10:15:23'),
  (59, 2, 21.0, 1, '2026-03-25 07:35:53'),
  (60, 2, 15.0, 0, NULL),
  (2, 3, 100.0, 1, '2026-04-27 00:29:27'),
  (3, 3, 100.0, 1, '2026-04-23 00:44:35'),
  (5, 3, 60.33, 0, NULL),
  (7, 3, 100.0, 1, '2026-04-24 20:53:35'),
  (9, 3, 54.42, 0, NULL),
  (12, 3, 100.0, 1, '2026-04-20 00:49:55'),
  (17, 3, 100.0, 1, '2026-04-24 09:48:59'),
  (18, 3, 100.0, 1, '2026-04-28 00:59:53'),
  (20, 3, 100.0, 1, '2026-04-29 06:52:22'),
  (24, 3, 71.01, 0, NULL),
  (25, 3, 41.29, 0, NULL),
  (29, 3, 31.7, 0, NULL),
  (33, 3, 74.12, 0, NULL),
  (34, 3, 100.0, 1, '2026-04-24 06:20:05'),
  (36, 3, 40.43, 0, NULL),
  (38, 3, 100.0, 1, '2026-04-23 03:53:56'),
  (41, 3, 100.0, 1, '2026-04-27 18:44:01'),
  (42, 3, 100.0, 1, '2026-04-19 22:15:57'),
  (44, 3, 75.86, 0, NULL),
  (46, 3, 20.44, 0, NULL);
INSERT INTO participacion_reto (miembro_id_miembro, reto_id_reto, progreso, completado, fecha_completado) VALUES
  (49, 3, 31.01, 0, NULL),
  (50, 3, 100.0, 1, '2026-04-26 18:13:32'),
  (51, 3, 68.66, 0, NULL),
  (53, 3, 89.81, 0, NULL),
  (54, 3, 100.0, 1, '2026-04-28 12:54:52'),
  (58, 3, 94.93, 0, NULL),
  (59, 3, 100.0, 1, '2026-04-27 04:56:22'),
  (60, 3, 91.53, 0, NULL),
  (3, 4, 1636.0, 0, NULL),
  (8, 4, 368.0, 0, NULL),
  (14, 4, 1428.0, 0, NULL),
  (17, 4, 2000.0, 1, '2026-05-28 07:17:59'),
  (18, 4, 2000.0, 1, '2026-05-30 16:01:59'),
  (24, 4, 2000.0, 1, '2026-05-23 18:20:25'),
  (33, 4, 2000.0, 1, '2026-05-29 06:06:26'),
  (42, 4, 1474.0, 0, NULL),
  (46, 4, 1765.0, 0, NULL),
  (49, 4, 2000.0, 1, '2026-05-27 17:04:50'),
  (54, 4, 1418.0, 0, NULL),
  (58, 4, 1255.0, 0, NULL),
  (59, 4, 2000.0, 1, '2026-05-21 14:26:58'),
  (60, 4, 1664.0, 0, NULL),
  (1, 5, 270.26, 0, NULL),
  (2, 5, 210.61, 0, NULL),
  (3, 5, 300.0, 1, '2026-07-05 17:01:57'),
  (5, 5, 258.57, 0, NULL),
  (7, 5, 300.0, 1, '2026-07-12 10:17:43'),
  (11, 5, 300.0, 1, '2026-07-02 06:50:23'),
  (14, 5, 300.0, 1, '2026-07-14 03:30:58'),
  (17, 5, 300.0, 1, '2026-07-13 19:32:06'),
  (18, 5, 193.6, 0, NULL),
  (21, 5, 262.06, 0, NULL),
  (23, 5, 300.0, 1, '2026-07-04 16:04:56'),
  (24, 5, 90.2, 0, NULL),
  (27, 5, 300.0, 1, '2026-07-03 21:43:11'),
  (33, 5, 300.0, 1, '2026-07-15 19:32:32'),
  (35, 5, 227.52, 0, NULL),
  (38, 5, 136.75, 0, NULL),
  (39, 5, 300.0, 1, '2026-07-01 21:48:32'),
  (40, 5, 300.0, 1, '2026-07-01 08:22:24'),
  (42, 5, 300.0, 1, '2026-07-06 05:14:21'),
  (44, 5, 231.52, 0, NULL),
  (50, 5, 300.0, 1, '2026-07-07 10:25:59'),
  (52, 5, 103.14, 0, NULL),
  (55, 5, 222.68, 0, NULL),
  (59, 5, 300.0, 1, '2026-07-11 17:33:59'),
  (60, 5, 300.0, 1, '2026-06-30 00:18:19'),
  (1, 6, 30.0, 1, '2026-08-25 03:31:09'),
  (2, 6, 16.0, 0, NULL),
  (6, 6, 22.0, 0, NULL);
INSERT INTO participacion_reto (miembro_id_miembro, reto_id_reto, progreso, completado, fecha_completado) VALUES
  (16, 6, 17.0, 0, NULL),
  (23, 6, 30.0, 1, '2026-08-23 23:05:09'),
  (33, 6, 19.0, 0, NULL),
  (35, 6, 30.0, 1, '2026-08-23 11:27:27'),
  (38, 6, 28.0, 0, NULL),
  (39, 6, 24.0, 0, NULL),
  (41, 6, 30.0, 1, '2026-08-21 00:47:04'),
  (43, 6, 30.0, 1, '2026-08-26 16:22:00'),
  (45, 6, 26.0, 0, NULL),
  (46, 6, 12.0, 0, NULL),
  (49, 6, 30.0, 1, '2026-08-27 23:55:23'),
  (50, 6, 30.0, 1, '2026-08-29 03:41:14'),
  (57, 6, 23.0, 0, NULL),
  (58, 6, 13.0, 0, NULL),
  (59, 6, 21.0, 0, NULL),
  (3, 7, 100.0, 1, '2026-09-28 08:14:31'),
  (14, 7, 21.98, 0, NULL),
  (16, 7, 98.39, 0, NULL),
  (17, 7, 100.0, 1, '2026-09-28 11:18:23'),
  (19, 7, 100.0, 1, '2026-09-28 02:35:30'),
  (31, 7, 34.74, 0, NULL),
  (35, 7, 27.48, 0, NULL),
  (38, 7, 78.14, 0, NULL),
  (39, 7, 68.11, 0, NULL),
  (40, 7, 100.0, 1, '2026-09-30 12:45:29'),
  (42, 7, 100.0, 1, '2026-09-25 15:40:54'),
  (47, 7, 100.0, 1, '2026-09-30 07:13:38'),
  (49, 7, 98.57, 0, NULL),
  (50, 7, 7.32, 0, NULL),
  (52, 7, 93.63, 0, NULL),
  (54, 7, 61.23, 0, NULL),
  (59, 7, 100.0, 1, '2026-09-23 15:23:48'),
  (60, 7, 75.08, 0, NULL),
  (2, 8, 17.0, 0, NULL),
  (4, 8, 6.0, 0, NULL),
  (5, 8, 10.0, 0, NULL),
  (8, 8, 14.0, 0, NULL),
  (11, 8, 9.0, 0, NULL),
  (12, 8, 13.0, 0, NULL),
  (20, 8, 14.0, 0, NULL),
  (25, 8, 13.0, 0, NULL),
  (26, 8, 20.0, 1, '2026-11-13 11:27:55'),
  (33, 8, 20.0, 1, '2026-11-11 23:13:55'),
  (34, 8, 20.0, 1, '2026-11-09 17:12:01'),
  (36, 8, 20.0, 1, '2026-11-01 17:27:37'),
  (38, 8, 11.0, 0, NULL),
  (40, 8, 14.0, 0, NULL),
  (43, 8, 19.0, 0, NULL),
  (45, 8, 11.0, 0, NULL),
  (46, 8, 8.0, 0, NULL);
INSERT INTO participacion_reto (miembro_id_miembro, reto_id_reto, progreso, completado, fecha_completado) VALUES
  (48, 8, 10.0, 0, NULL),
  (49, 8, 5.0, 0, NULL),
  (53, 8, 20.0, 1, '2026-10-30 08:06:09'),
  (54, 8, 20.0, 1, '2026-11-01 00:58:15'),
  (57, 8, 20.0, 1, '2026-10-29 03:17:07'),
  (59, 8, 20.0, 1, '2026-11-03 12:55:34'),
  (60, 8, 20.0, 1, '2026-11-04 17:59:41'),
  (2, 9, 54.95, 0, NULL),
  (3, 9, 23.43, 0, NULL),
  (4, 9, 35.59, 0, NULL),
  (7, 9, 41.44, 0, NULL),
  (12, 9, 31.3, 0, NULL),
  (14, 9, 39.52, 0, NULL),
  (17, 9, 39.8, 0, NULL),
  (18, 9, 48.84, 0, NULL),
  (21, 9, 42.95, 0, NULL),
  (25, 9, 75.0, 1, '2026-11-17 11:42:08'),
  (26, 9, 47.41, 0, NULL),
  (29, 9, 4.43, 0, NULL),
  (33, 9, 51.58, 0, NULL),
  (35, 9, 42.73, 0, NULL),
  (38, 9, 75.0, 1, '2026-11-16 14:57:26'),
  (39, 9, 41.27, 0, NULL),
  (48, 9, 43.07, 0, NULL),
  (52, 9, 37.65, 0, NULL),
  (54, 9, 54.52, 0, NULL),
  (58, 9, 34.55, 0, NULL),
  (60, 9, 47.98, 0, NULL),
  (5, 10, 0, 0, NULL),
  (14, 10, 0, 0, NULL),
  (15, 10, 0, 0, NULL),
  (23, 10, 0, 0, NULL),
  (24, 10, 0, 0, NULL),
  (33, 10, 0, 0, NULL),
  (35, 10, 0, 0, NULL),
  (44, 10, 0, 0, NULL),
  (48, 10, 0, 0, NULL),
  (53, 10, 0, 0, NULL),
  (57, 10, 0, 0, NULL),
  (58, 10, 0, 0, NULL);

-- ------------------------------------------------ puntos (solo asistencias y retos completados)
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 11, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 12, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 13, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 29, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 33, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 34, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 35, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 36, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 37, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 38, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 49, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 51, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 54, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 58, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 59, 1, NULL),
  (200, '2026-02-15 11:00:00', 'Asistencia: Carrera KAO 5K de verano', 60, 1, NULL),
  (300, '2026-02-19 08:15:19', 'Reto completado: Reto 50K de febrero', 33, NULL, 1),
  (300, '2026-02-19 09:14:49', 'Reto completado: Reto 50K de febrero', 34, NULL, 1),
  (300, '2026-02-19 15:28:11', 'Reto completado: Reto 50K de febrero', 54, NULL, 1),
  (300, '2026-02-23 16:36:24', 'Reto completado: Reto 50K de febrero', 51, NULL, 1),
  (300, '2026-02-24 16:05:23', 'Reto completado: Reto 50K de febrero', 59, NULL, 1),
  (300, '2026-02-25 06:23:43', 'Reto completado: Reto 50K de febrero', 18, NULL, 1),
  (300, '2026-02-25 15:31:45', 'Reto completado: Reto 50K de febrero', 58, NULL, 1),
  (300, '2026-02-28 21:47:49', 'Reto completado: Reto 50K de febrero', 12, NULL, 1),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 2, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 5, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 9, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 11, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 12, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 17, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 18, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 24, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 25, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 29, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 33, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 34, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 35, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 37, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 38, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 42, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 46, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 49, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 50, 2, NULL),
  (150, '2026-03-08 13:00:00', 'Asistencia: Clase masiva de crossfit', 60, 2, NULL),
  (250, '2026-03-21 05:43:37', 'Reto completado: 21 días de entrenamiento', 42, NULL, 2),
  (250, '2026-03-21 20:45:16', 'Reto completado: 21 días de entrenamiento', 50, NULL, 2),
  (250, '2026-03-23 01:25:53', 'Reto completado: 21 días de entrenamiento', 29, NULL, 2),
  (250, '2026-03-23 23:19:06', 'Reto completado: 21 días de entrenamiento', 36, NULL, 2),
  (250, '2026-03-25 00:18:17', 'Reto completado: 21 días de entrenamiento', 35, NULL, 2),
  (250, '2026-03-25 06:50:30', 'Reto completado: 21 días de entrenamiento', 2, NULL, 2);
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (250, '2026-03-25 07:35:53', 'Reto completado: 21 días de entrenamiento', 59, NULL, 2),
  (250, '2026-03-25 18:01:40', 'Reto completado: 21 días de entrenamiento', 25, NULL, 2),
  (250, '2026-03-30 10:15:23', 'Reto completado: 21 días de entrenamiento', 58, NULL, 2),
  (250, '2026-03-30 17:22:21', 'Reto completado: 21 días de entrenamiento', 33, NULL, 2),
  (250, '2026-03-31 19:32:45', 'Reto completado: 21 días de entrenamiento', 5, NULL, 2),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 2, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 3, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 5, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 9, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 11, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 15, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 17, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 18, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 25, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 27, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 29, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 31, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 34, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 36, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 37, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 38, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 40, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 41, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 42, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 44, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 46, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 50, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 51, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 54, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 58, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 59, 3, NULL),
  (180, '2026-04-11 23:00:00', 'Asistencia: Ciclopaseo nocturno', 60, 3, NULL),
  (500, '2026-04-19 22:15:57', 'Reto completado: Reto 100K de abril', 42, NULL, 3),
  (500, '2026-04-20 00:49:55', 'Reto completado: Reto 100K de abril', 12, NULL, 3),
  (500, '2026-04-23 00:44:35', 'Reto completado: Reto 100K de abril', 3, NULL, 3),
  (500, '2026-04-23 03:53:56', 'Reto completado: Reto 100K de abril', 38, NULL, 3),
  (500, '2026-04-24 06:20:05', 'Reto completado: Reto 100K de abril', 34, NULL, 3),
  (500, '2026-04-24 09:48:59', 'Reto completado: Reto 100K de abril', 17, NULL, 3),
  (500, '2026-04-24 20:53:35', 'Reto completado: Reto 100K de abril', 7, NULL, 3),
  (500, '2026-04-26 18:13:32', 'Reto completado: Reto 100K de abril', 50, NULL, 3),
  (500, '2026-04-27 00:29:27', 'Reto completado: Reto 100K de abril', 2, NULL, 3),
  (500, '2026-04-27 04:56:22', 'Reto completado: Reto 100K de abril', 59, NULL, 3),
  (500, '2026-04-27 18:44:01', 'Reto completado: Reto 100K de abril', 41, NULL, 3),
  (500, '2026-04-28 00:59:53', 'Reto completado: Reto 100K de abril', 18, NULL, 3),
  (500, '2026-04-28 12:54:52', 'Reto completado: Reto 100K de abril', 54, NULL, 3),
  (500, '2026-04-29 06:52:22', 'Reto completado: Reto 100K de abril', 20, NULL, 3),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 2, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 3, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 5, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 8, 4, NULL);
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 12, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 18, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 20, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 22, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 33, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 35, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 38, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 42, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 49, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 52, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 54, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 58, 4, NULL),
  (120, '2026-05-03 10:30:00', 'Asistencia: Yoga al amanecer', 60, 4, NULL),
  (200, '2026-05-21 14:26:58', 'Reto completado: Desafío de sentadillas', 59, NULL, 4),
  (200, '2026-05-23 18:20:25', 'Reto completado: Desafío de sentadillas', 24, NULL, 4),
  (200, '2026-05-27 17:04:50', 'Reto completado: Desafío de sentadillas', 49, NULL, 4),
  (200, '2026-05-28 07:17:59', 'Reto completado: Desafío de sentadillas', 17, NULL, 4),
  (200, '2026-05-29 06:06:26', 'Reto completado: Desafío de sentadillas', 33, NULL, 4),
  (200, '2026-05-30 16:01:59', 'Reto completado: Desafío de sentadillas', 18, NULL, 4),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 1, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 2, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 3, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 4, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 5, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 7, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 8, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 9, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 11, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 12, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 13, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 14, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 17, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 18, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 20, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 21, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 23, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 25, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 27, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 28, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 29, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 31, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 34, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 36, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 38, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 39, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 41, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 42, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 44, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 45, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 46, 5, NULL);
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 47, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 49, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 50, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 51, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 52, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 53, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 54, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 55, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 57, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 58, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 59, 5, NULL),
  (300, '2026-06-14 11:00:00', 'Asistencia: Carrera KAO 10K', 60, 5, NULL),
  (600, '2026-06-30 00:18:19', 'Reto completado: Reto ciclista 300K', 60, NULL, 5),
  (600, '2026-07-01 08:22:24', 'Reto completado: Reto ciclista 300K', 40, NULL, 5),
  (600, '2026-07-01 21:48:32', 'Reto completado: Reto ciclista 300K', 39, NULL, 5),
  (600, '2026-07-02 06:50:23', 'Reto completado: Reto ciclista 300K', 11, NULL, 5),
  (600, '2026-07-03 21:43:11', 'Reto completado: Reto ciclista 300K', 27, NULL, 5),
  (600, '2026-07-04 16:04:56', 'Reto completado: Reto ciclista 300K', 23, NULL, 5),
  (600, '2026-07-05 17:01:57', 'Reto completado: Reto ciclista 300K', 3, NULL, 5),
  (600, '2026-07-06 05:14:21', 'Reto completado: Reto ciclista 300K', 42, NULL, 5),
  (600, '2026-07-07 10:25:59', 'Reto completado: Reto ciclista 300K', 50, NULL, 5),
  (600, '2026-07-11 17:33:59', 'Reto completado: Reto ciclista 300K', 59, NULL, 5),
  (600, '2026-07-12 10:17:43', 'Reto completado: Reto ciclista 300K', 7, NULL, 5),
  (600, '2026-07-13 19:32:06', 'Reto completado: Reto ciclista 300K', 17, NULL, 5),
  (600, '2026-07-14 03:30:58', 'Reto completado: Reto ciclista 300K', 14, NULL, 5),
  (600, '2026-07-15 19:32:32', 'Reto completado: Reto ciclista 300K', 33, NULL, 5),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 2, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 3, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 4, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 5, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 6, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 7, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 14, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 16, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 17, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 18, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 21, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 23, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 24, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 30, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 33, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 34, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 35, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 37, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 39, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 41, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 42, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 43, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 45, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 48, 6, NULL);
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 49, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 50, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 52, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 53, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 55, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 59, 6, NULL),
  (400, '2026-07-19 10:00:00', 'Asistencia: Trail Cotopaxi 15K', 60, 6, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 1, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 2, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 3, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 6, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 16, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 18, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 25, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 26, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 27, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 30, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 34, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 38, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 41, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 42, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 44, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 45, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 46, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 50, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 52, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 53, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 58, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 59, 7, NULL),
  (200, '2026-08-09 12:00:00', 'Asistencia: Bootcamp funcional', 60, 7, NULL),
  (300, '2026-08-21 00:47:04', 'Reto completado: 30 días activo', 41, NULL, 6),
  (300, '2026-08-23 11:27:27', 'Reto completado: 30 días activo', 35, NULL, 6),
  (300, '2026-08-23 23:05:09', 'Reto completado: 30 días activo', 23, NULL, 6),
  (300, '2026-08-25 03:31:09', 'Reto completado: 30 días activo', 1, NULL, 6),
  (300, '2026-08-26 16:22:00', 'Reto completado: 30 días activo', 43, NULL, 6),
  (300, '2026-08-27 23:55:23', 'Reto completado: 30 días activo', 49, NULL, 6),
  (300, '2026-08-29 03:41:14', 'Reto completado: 30 días activo', 50, NULL, 6),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 2, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 3, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 4, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 7, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 9, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 16, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 17, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 18, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 19, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 20, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 21, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 23, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 25, 8, NULL);
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 27, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 30, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 31, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 35, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 36, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 37, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 39, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 41, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 42, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 43, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 45, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 46, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 47, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 52, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 55, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 57, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 58, 8, NULL),
  (450, '2026-09-13 10:00:00', 'Asistencia: Media maratón KAO 21K', 60, 8, NULL),
  (500, '2026-09-23 15:23:48', 'Reto completado: Reto 100K de septiembre', 59, NULL, 7),
  (500, '2026-09-25 15:40:54', 'Reto completado: Reto 100K de septiembre', 42, NULL, 7),
  (500, '2026-09-28 02:35:30', 'Reto completado: Reto 100K de septiembre', 19, NULL, 7),
  (500, '2026-09-28 08:14:31', 'Reto completado: Reto 100K de septiembre', 3, NULL, 7),
  (500, '2026-09-28 11:18:23', 'Reto completado: Reto 100K de septiembre', 17, NULL, 7),
  (500, '2026-09-30 07:13:38', 'Reto completado: Reto 100K de septiembre', 47, NULL, 7),
  (500, '2026-09-30 12:45:29', 'Reto completado: Reto 100K de septiembre', 40, NULL, 7),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 2, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 3, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 5, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 6, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 8, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 16, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 21, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 23, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 24, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 26, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 27, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 31, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 34, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 35, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 36, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 40, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 43, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 46, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 58, 9, NULL),
  (180, '2026-10-04 14:00:00', 'Asistencia: Spinning solidario', 59, 9, NULL),
  (350, '2026-10-29 03:17:07', 'Reto completado: 20 sesiones funcionales', 57, NULL, 8),
  (350, '2026-10-30 08:06:09', 'Reto completado: 20 sesiones funcionales', 53, NULL, 8),
  (350, '2026-11-01 00:58:15', 'Reto completado: 20 sesiones funcionales', 54, NULL, 8),
  (350, '2026-11-01 17:27:37', 'Reto completado: 20 sesiones funcionales', 36, NULL, 8),
  (350, '2026-11-03 12:55:34', 'Reto completado: 20 sesiones funcionales', 59, NULL, 8);
INSERT INTO movimiento_puntos (puntos_mov, fecha_mov, descripcion_mov, miembro_id_miembro, evento_id_evento, reto_id_reto) VALUES
  (350, '2026-11-04 17:59:41', 'Reto completado: 20 sesiones funcionales', 60, NULL, 8),
  (350, '2026-11-09 17:12:01', 'Reto completado: 20 sesiones funcionales', 34, NULL, 8),
  (350, '2026-11-11 23:13:55', 'Reto completado: 20 sesiones funcionales', 33, NULL, 8),
  (350, '2026-11-13 11:27:55', 'Reto completado: 20 sesiones funcionales', 26, NULL, 8),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 2, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 3, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 6, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 7, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 9, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 11, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 12, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 14, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 16, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 19, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 20, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 22, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 23, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 25, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 27, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 33, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 35, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 36, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 37, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 38, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 40, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 41, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 42, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 43, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 45, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 46, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 47, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 49, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 50, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 52, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 54, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 55, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 57, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 59, 11, NULL),
  (150, '2026-11-15 12:00:00', 'Asistencia: Caminata familiar', 60, 11, NULL),
  (400, '2026-11-16 14:57:26', 'Reto completado: Reto 75K de noviembre', 38, NULL, 9),
  (400, '2026-11-17 11:42:08', 'Reto completado: Reto 75K de noviembre', 25, NULL, 9);

-- ------------------------------------------------ tienda
INSERT INTO producto (id_producto, nombre_producto, descripcion_producto, precio_producto, stock_producto, estado_producto, categoria_producto_id_categoria_producto) VALUES
  (1, 'Camiseta Dry KAO', 'Camiseta de secado rápido con tejido transpirable.', 24.9, 21, 1, 1),
  (2, 'Camiseta manga larga Thermal', 'Primera capa térmica para entrenar en clima frío.', 32.5, 15, 1, 1),
  (3, 'Short running 2 en 1', 'Short con licra interna y bolsillo para llaves.', 29.9, 0, 1, 1),
  (4, 'Licra larga compresión', 'Licra de compresión para running y training.', 39.9, 43, 1, 1),
  (5, 'Chaqueta cortavientos', 'Chaqueta liviana e impermeable con capucha.', 64.9, 30, 1, 1),
  (6, 'Top deportivo soporte alto', 'Top con soporte alto para actividades de impacto.', 27.5, 44, 1, 1),
  (7, 'Buzo con capucha KAO', 'Buzo de algodón perchado para calentamiento.', 49.9, 46, 1, 1),
  (8, 'Zapatilla running Velocity', 'Zapatilla de amortiguación media para ritmo diario.', 119.9, 13, 1, 2),
  (9, 'Zapatilla trail Andes', 'Suela de alto agarre para senderos y montaña.', 139.9, 58, 1, 2),
  (10, 'Zapatilla training Flex', 'Base estable para gimnasio y entrenamiento funcional.', 94.9, 32, 1, 2),
  (11, 'Sandalia recovery', 'Sandalia de espuma para recuperación post entrenamiento.', 34.9, 31, 1, 2),
  (12, 'Botella térmica 750 ml', 'Mantiene el agua fría por 24 horas.', 19.9, 0, 1, 3),
  (13, 'Mochila hidratación 10 L', 'Mochila con bolsa de hidratación de 2 litros.', 54.9, 48, 1, 3),
  (14, 'Gorra running ligera', 'Gorra de secado rápido con protección UV.', 17.9, 41, 1, 3),
  (15, 'Reloj GPS deportivo', 'Reloj con GPS, pulsómetro y 20 perfiles deportivos.', 189.9, 53, 1, 3),
  (16, 'Medias técnicas pack x3', 'Medias con refuerzo en talón y puntera.', 14.9, 34, 1, 3),
  (17, 'Banda de pulso pectoral', 'Sensor de frecuencia cardiaca con Bluetooth.', 59.9, 15, 1, 3),
  (18, 'Caminador VIP 698 2HP', 'Motor de 2 HP, consola digital, inclinación y sensor de pulso.', 649.0, 2, 1, 4),
  (19, 'Bicicleta estática Spin Pro', 'Volante de 18 kg y resistencia magnética.', 489.0, 5, 1, 4),
  (20, 'Elíptica Home Fit', '8 niveles de resistencia y monitor de calorías.', 559.0, 12, 1, 4),
  (21, 'Remo magnético R200', 'Remo plegable con 16 niveles de resistencia.', 699.0, 5, 0, 4),
  (22, 'Mancuernas ajustables 20 kg', 'Par de mancuernas con discos intercambiables.', 89.9, 31, 1, 5),
  (23, 'Colchoneta yoga 6 mm', 'Colchoneta antideslizante con correa de transporte.', 24.9, 53, 1, 5),
  (24, 'Set de ligas de resistencia', '5 ligas de distinta tensión con bolsa.', 21.9, 59, 1, 5),
  (25, 'Balón medicinal 6 kg', 'Balón con agarre texturizado para entrenamiento funcional.', 34.9, 12, 1, 5),
  (26, 'Cuerda de saltar speed', 'Cuerda de acero con rodamientos para alta velocidad.', 12.9, 32, 1, 5),
  (27, 'Rodillo de espuma', 'Rodillo para liberación miofascial.', 22.9, 44, 1, 5),
  (28, 'Kettlebell 12 kg', 'Kettlebell de hierro fundido con base plana.', 42.9, 10, 1, 5);

-- porcentaje_descuento = descuento del plan que tenía el miembro en la fecha de la compra
INSERT INTO pedido (id_pedido, fecha_pedido, porcentaje_descuento, miembro_id_miembro, estado_pedido_id_estado_pedido) VALUES
  (1, '2026-07-17 13:30:00', 0.0, 1, 4),
  (2, '2026-09-19 16:54:00', 20.0, 2, 4),
  (3, '2026-10-16 07:55:00', 20.0, 2, 4),
  (4, '2026-11-08 07:41:00', 20.0, 3, 4),
  (5, '2026-10-29 03:06:00', 20.0, 3, 4),
  (6, '2026-11-18 03:49:00', 20.0, 3, 4),
  (7, '2026-10-13 20:59:00', 10.0, 4, 4),
  (8, '2026-11-17 17:22:00', 10.0, 4, 4),
  (9, '2026-11-17 17:35:00', 10.0, 4, 3),
  (10, '2026-09-11 17:25:00', 10.0, 5, 4),
  (11, '2026-07-29 19:04:00', 10.0, 5, 5),
  (12, '2026-09-05 12:50:00', 10.0, 5, 4),
  (13, '2026-09-27 07:51:00', 10.0, 5, 4),
  (14, '2026-09-12 00:51:00', 10.0, 5, 4),
  (15, '2026-11-11 16:09:00', 10.0, 5, 4),
  (16, '2026-10-27 04:29:00', 10.0, 5, 4),
  (17, '2026-08-31 22:22:00', 0.0, 6, 4),
  (18, '2026-09-10 10:18:00', 0.0, 6, 2),
  (19, '2026-06-09 18:54:00', 0.0, 6, 4),
  (20, '2026-08-12 08:02:00', 10.0, 7, 4),
  (21, '2026-11-13 10:07:00', 10.0, 7, 4),
  (22, '2026-10-24 13:06:00', 10.0, 7, 5),
  (23, '2026-07-25 04:56:00', 10.0, 7, 4),
  (24, '2026-09-27 17:30:00', 10.0, 7, 4),
  (25, '2026-06-10 11:24:00', 0.0, 8, 4),
  (26, '2026-07-20 11:38:00', 0.0, 8, 4),
  (27, '2026-09-17 03:57:00', 0.0, 8, 4),
  (28, '2026-09-20 12:56:00', 0.0, 8, 4),
  (29, '2026-09-20 19:11:00', 0.0, 8, 4),
  (30, '2026-11-08 01:47:00', 10.0, 9, 4),
  (31, '2026-09-17 03:09:00', 0.0, 10, 4),
  (32, '2026-11-07 00:33:00', 10.0, 11, 2),
  (33, '2026-11-04 16:56:00', 10.0, 12, 4),
  (34, '2026-07-11 00:13:00', 10.0, 12, 2),
  (35, '2026-09-12 15:13:00', 10.0, 12, 4),
  (36, '2026-05-28 20:04:00', 0.0, 13, 4),
  (37, '2026-11-08 07:52:00', 0.0, 13, 4),
  (38, '2026-11-19 07:56:00', 10.0, 14, 3),
  (39, '2026-10-10 22:03:00', 10.0, 14, 4),
  (40, '2026-08-12 06:08:00', 10.0, 14, 5),
  (41, '2026-05-30 23:05:00', 0.0, 15, 4),
  (42, '2026-10-15 15:21:00', 0.0, 15, 2),
  (43, '2026-07-17 23:17:00', 0.0, 15, 5),
  (44, '2026-10-04 20:00:00', 10.0, 16, 4),
  (45, '2026-10-13 06:19:00', 10.0, 16, 4),
  (46, '2026-11-05 03:46:00', 10.0, 16, 4),
  (47, '2026-11-18 18:58:00', 10.0, 16, 3),
  (48, '2026-09-29 07:59:00', 20.0, 17, 4),
  (49, '2026-09-21 19:14:00', 20.0, 17, 4),
  (50, '2026-09-28 04:11:00', 20.0, 17, 4);
INSERT INTO pedido (id_pedido, fecha_pedido, porcentaje_descuento, miembro_id_miembro, estado_pedido_id_estado_pedido) VALUES
  (51, '2026-11-18 18:01:00', 20.0, 18, 3),
  (52, '2026-11-19 11:00:00', 20.0, 18, 3),
  (53, '2026-09-30 06:22:00', 20.0, 18, 4),
  (54, '2026-11-19 12:49:00', 10.0, 19, 3),
  (55, '2026-10-28 20:03:00', 10.0, 20, 4),
  (56, '2026-09-19 21:39:00', 10.0, 21, 4),
  (57, '2026-04-15 12:29:00', 0.0, 22, 4),
  (58, '2026-07-09 19:08:00', 0.0, 22, 4),
  (59, '2026-05-06 02:51:00', 0.0, 22, 4),
  (60, '2026-08-31 12:09:00', 10.0, 23, 4),
  (61, '2026-10-01 06:29:00', 10.0, 23, 4),
  (62, '2026-10-11 03:40:00', 10.0, 23, 4),
  (63, '2026-10-13 18:16:00', 10.0, 23, 4),
  (64, '2026-08-29 01:49:00', 10.0, 23, 4),
  (65, '2026-10-06 13:18:00', 0.0, 24, 4),
  (66, '2026-08-27 02:20:00', 10.0, 25, 5),
  (67, '2026-08-19 18:23:00', 10.0, 25, 5),
  (68, '2026-10-10 14:14:00', 10.0, 25, 2),
  (69, '2026-09-22 23:21:00', 10.0, 25, 4),
  (70, '2026-10-08 19:05:00', 0.0, 26, 4),
  (71, '2026-10-21 06:26:00', 0.0, 26, 4),
  (72, '2026-09-19 06:15:00', 0.0, 26, 4),
  (73, '2026-10-01 04:43:00', 10.0, 27, 4),
  (74, '2026-06-28 15:15:00', 0.0, 28, 4),
  (75, '2026-07-05 17:08:00', 0.0, 28, 4),
  (76, '2026-10-13 19:00:00', 10.0, 29, 5),
  (77, '2026-10-05 03:41:00', 10.0, 29, 4),
  (78, '2026-10-14 18:30:00', 10.0, 29, 2),
  (79, '2026-11-03 00:45:00', 10.0, 29, 4),
  (80, '2026-11-22 04:49:00', 10.0, 30, 1),
  (81, '2026-10-13 07:32:00', 10.0, 30, 4),
  (82, '2026-10-17 01:52:00', 10.0, 30, 4),
  (83, '2026-07-14 09:01:00', 0.0, 32, 4),
  (84, '2026-09-10 22:09:00', 0.0, 32, 5),
  (85, '2026-08-19 18:46:00', 10.0, 35, 4),
  (86, '2026-09-03 18:58:00', 10.0, 35, 4),
  (87, '2026-10-06 22:08:00', 10.0, 35, 4),
  (88, '2026-10-02 17:21:00', 10.0, 35, 4),
  (89, '2026-11-18 15:33:00', 10.0, 35, 3),
  (90, '2026-08-15 13:40:00', 10.0, 35, 4),
  (91, '2026-10-26 02:01:00', 10.0, 36, 5),
  (92, '2026-11-16 18:26:00', 10.0, 37, 3),
  (93, '2026-10-21 09:49:00', 10.0, 37, 4),
  (94, '2026-11-12 03:25:00', 10.0, 38, 4),
  (95, '2026-07-13 14:33:00', 10.0, 38, 4),
  (96, '2026-07-22 03:16:00', 10.0, 39, 4),
  (97, '2026-08-31 11:04:00', 10.0, 39, 4),
  (98, '2026-11-02 06:32:00', 10.0, 40, 4),
  (99, '2026-11-05 06:02:00', 10.0, 40, 4),
  (100, '2026-10-19 21:05:00', 10.0, 40, 4);
INSERT INTO pedido (id_pedido, fecha_pedido, porcentaje_descuento, miembro_id_miembro, estado_pedido_id_estado_pedido) VALUES
  (101, '2026-08-03 18:20:00', 10.0, 41, 4),
  (102, '2026-11-15 06:47:00', 10.0, 41, 4),
  (103, '2026-07-30 06:33:00', 10.0, 41, 4),
  (104, '2026-11-20 06:39:00', 10.0, 41, 3),
  (105, '2026-08-27 16:17:00', 10.0, 41, 4),
  (106, '2026-09-02 20:52:00', 20.0, 42, 4),
  (107, '2026-07-23 13:34:00', 20.0, 42, 4),
  (108, '2026-08-26 08:03:00', 20.0, 42, 4),
  (109, '2026-11-20 06:57:00', 20.0, 42, 3),
  (110, '2026-10-31 04:25:00', 20.0, 42, 4),
  (111, '2026-10-06 11:27:00', 20.0, 42, 4),
  (112, '2026-11-13 02:33:00', 10.0, 43, 4),
  (113, '2026-09-30 15:30:00', 10.0, 43, 4),
  (114, '2026-02-27 22:07:00', 0.0, 44, 4),
  (115, '2026-03-07 09:11:00', 0.0, 44, 4),
  (116, '2026-08-02 08:51:00', 0.0, 44, 4),
  (117, '2026-10-08 10:20:00', 10.0, 45, 4),
  (118, '2026-09-16 14:06:00', 10.0, 46, 4),
  (119, '2026-11-03 23:16:00', 10.0, 47, 4),
  (120, '2026-07-30 12:56:00', 0.0, 48, 4),
  (121, '2026-08-14 12:58:00', 10.0, 49, 4),
  (122, '2026-09-20 19:05:00', 10.0, 49, 4),
  (123, '2026-10-18 07:55:00', 20.0, 50, 4),
  (124, '2026-11-13 07:53:00', 20.0, 50, 2),
  (125, '2026-01-14 07:40:00', 0.0, 51, 5),
  (126, '2026-08-12 05:04:00', 10.0, 52, 4),
  (127, '2026-09-08 16:48:00', 10.0, 52, 4),
  (128, '2026-11-09 18:20:00', 10.0, 52, 4),
  (129, '2026-08-13 15:15:00', 10.0, 52, 4),
  (130, '2026-11-07 08:22:00', 10.0, 53, 4),
  (131, '2026-07-23 07:00:00', 10.0, 54, 4),
  (132, '2026-09-27 03:23:00', 10.0, 54, 4),
  (133, '2026-10-08 13:13:00', 10.0, 54, 4),
  (134, '2026-11-11 19:39:00', 10.0, 54, 4),
  (135, '2026-09-23 09:35:00', 10.0, 55, 4),
  (136, '2026-09-16 08:52:00', 0.0, 56, 4),
  (137, '2026-10-07 18:17:00', 0.0, 56, 4),
  (138, '2026-10-31 21:11:00', 10.0, 57, 4),
  (139, '2026-06-25 08:29:00', 10.0, 58, 4),
  (140, '2026-10-25 06:19:00', 10.0, 58, 4),
  (141, '2026-08-27 08:40:00', 10.0, 58, 4),
  (142, '2026-05-18 13:45:00', 10.0, 58, 4),
  (143, '2026-11-04 06:11:00', 10.0, 58, 4),
  (144, '2026-09-25 19:22:00', 20.0, 59, 4),
  (145, '2026-07-17 02:43:00', 20.0, 59, 2),
  (146, '2026-07-31 07:34:00', 20.0, 59, 5),
  (147, '2026-08-05 04:13:00', 20.0, 59, 5),
  (148, '2026-10-28 22:22:00', 20.0, 59, 4),
  (149, '2026-10-19 04:34:00', 20.0, 59, 2),
  (150, '2026-09-17 04:43:00', 20.0, 59, 5);
INSERT INTO pedido (id_pedido, fecha_pedido, porcentaje_descuento, miembro_id_miembro, estado_pedido_id_estado_pedido) VALUES
  (151, '2026-09-06 14:04:00', 20.0, 59, 4),
  (152, '2026-09-28 13:08:00', 20.0, 60, 4),
  (153, '2026-10-18 17:40:00', 20.0, 60, 4),
  (154, '2026-10-26 01:05:00', 20.0, 60, 4),
  (155, '2026-10-02 09:08:00', 20.0, 60, 2);

INSERT INTO detalle_pedido (pedido_id_pedido, producto_id_producto, cantidad_pedido, precio_unitario) VALUES
  (1, 7, 1, 49.9),
  (1, 13, 1, 54.9),
  (2, 3, 2, 29.9),
  (2, 7, 2, 49.9),
  (2, 9, 1, 139.9),
  (2, 16, 1, 14.9),
  (3, 1, 1, 24.9),
  (3, 9, 1, 139.9),
  (3, 14, 1, 17.9),
  (3, 16, 1, 14.9),
  (4, 13, 1, 54.9),
  (4, 23, 2, 24.9),
  (4, 24, 1, 21.9),
  (4, 25, 1, 34.9),
  (5, 8, 1, 119.9),
  (5, 14, 1, 17.9),
  (5, 16, 2, 14.9),
  (6, 12, 3, 19.9),
  (7, 20, 1, 559.0),
  (8, 10, 1, 94.9),
  (9, 27, 1, 22.9),
  (10, 4, 1, 39.9),
  (10, 27, 1, 22.9),
  (11, 1, 1, 24.9),
  (11, 2, 1, 32.5),
  (12, 16, 1, 14.9),
  (13, 5, 2, 64.9),
  (13, 26, 1, 12.9),
  (14, 4, 1, 39.9),
  (15, 1, 1, 24.9),
  (15, 16, 1, 14.9),
  (16, 4, 1, 39.9),
  (16, 12, 1, 19.9),
  (16, 16, 1, 14.9),
  (17, 14, 1, 17.9),
  (17, 16, 1, 14.9),
  (17, 28, 1, 42.9),
  (18, 3, 1, 29.9),
  (18, 4, 1, 39.9),
  (18, 13, 1, 54.9),
  (19, 6, 2, 26.12),
  (20, 25, 1, 34.9),
  (21, 6, 1, 27.5),
  (21, 11, 2, 34.9),
  (22, 18, 1, 649.0),
  (23, 24, 1, 21.9),
  (24, 13, 1, 54.9),
  (25, 24, 1, 20.8),
  (26, 1, 2, 24.9),
  (26, 7, 1, 49.9),
  (26, 14, 1, 17.9),
  (27, 5, 1, 64.9),
  (28, 12, 1, 19.9),
  (29, 3, 1, 29.9),
  (29, 10, 2, 94.9),
  (30, 6, 1, 27.5),
  (30, 10, 2, 94.9),
  (30, 17, 1, 59.9),
  (31, 1, 1, 24.9),
  (32, 24, 2, 21.9),
  (33, 4, 1, 39.9),
  (33, 7, 2, 49.9),
  (34, 8, 1, 119.9),
  (35, 19, 1, 489.0),
  (36, 28, 1, 40.75),
  (37, 14, 1, 17.9),
  (38, 9, 1, 139.9),
  (39, 2, 1, 32.5),
  (39, 3, 2, 29.9),
  (40, 1, 1, 24.9),
  (40, 2, 1, 32.5),
  (40, 12, 1, 19.9),
  (41, 11, 1, 33.15),
  (41, 23, 2, 23.65),
  (42, 12, 1, 19.9),
  (42, 24, 1, 21.9),
  (43, 6, 1, 27.5),
  (44, 3, 1, 29.9),
  (45, 10, 2, 94.9),
  (46, 2, 3, 32.5);
INSERT INTO detalle_pedido (pedido_id_pedido, producto_id_producto, cantidad_pedido, precio_unitario) VALUES
  (46, 7, 1, 49.9),
  (46, 22, 1, 89.9),
  (47, 2, 1, 32.5),
  (47, 25, 2, 34.9),
  (48, 12, 2, 19.9),
  (48, 16, 1, 14.9),
  (49, 8, 1, 119.9),
  (50, 7, 1, 49.9),
  (50, 24, 2, 21.9),
  (51, 9, 1, 139.9),
  (51, 14, 3, 17.9),
  (52, 3, 1, 29.9),
  (52, 6, 1, 27.5),
  (52, 12, 1, 19.9),
  (53, 19, 1, 489.0),
  (54, 2, 1, 32.5),
  (54, 8, 1, 119.9),
  (54, 12, 1, 19.9),
  (55, 16, 1, 14.9),
  (56, 10, 2, 94.9),
  (56, 14, 1, 17.9),
  (57, 2, 1, 30.88),
  (57, 12, 3, 18.9),
  (57, 22, 1, 85.41),
  (57, 23, 1, 23.65),
  (58, 1, 1, 24.9),
  (59, 12, 1, 18.9),
  (60, 6, 1, 27.5),
  (60, 15, 1, 189.9),
  (61, 2, 2, 32.5),
  (62, 7, 2, 49.9),
  (63, 26, 1, 12.9),
  (64, 1, 1, 24.9),
  (65, 14, 1, 17.9),
  (65, 23, 1, 24.9),
  (65, 26, 1, 12.9),
  (66, 1, 2, 24.9),
  (66, 4, 2, 39.9),
  (66, 12, 1, 19.9),
  (66, 24, 2, 21.9),
  (67, 12, 1, 19.9),
  (68, 11, 2, 34.9),
  (68, 16, 1, 14.9),
  (68, 26, 2, 12.9),
  (69, 1, 1, 24.9),
  (69, 3, 1, 29.9),
  (69, 13, 1, 54.9),
  (70, 3, 1, 29.9),
  (71, 7, 1, 49.9),
  (71, 23, 1, 24.9),
  (72, 8, 1, 119.9),
  (73, 5, 1, 64.9),
  (73, 7, 2, 49.9),
  (74, 3, 1, 28.4),
  (74, 16, 1, 14.15),
  (75, 26, 1, 12.9),
  (76, 1, 1, 24.9),
  (76, 3, 1, 29.9),
  (77, 7, 1, 49.9),
  (78, 6, 1, 27.5),
  (78, 16, 1, 14.9),
  (78, 27, 2, 22.9),
  (79, 6, 1, 27.5),
  (79, 7, 1, 49.9),
  (79, 26, 2, 12.9),
  (80, 2, 2, 32.5),
  (81, 3, 1, 29.9),
  (81, 6, 2, 27.5),
  (81, 22, 1, 89.9),
  (81, 23, 1, 24.9),
  (82, 4, 1, 39.9),
  (83, 9, 1, 139.9),
  (84, 2, 1, 32.5),
  (85, 27, 1, 22.9),
  (86, 25, 2, 34.9),
  (87, 11, 1, 34.9),
  (87, 16, 2, 14.9),
  (87, 17, 1, 59.9),
  (87, 28, 1, 42.9),
  (88, 7, 1, 49.9);
INSERT INTO detalle_pedido (pedido_id_pedido, producto_id_producto, cantidad_pedido, precio_unitario) VALUES
  (88, 23, 1, 24.9),
  (89, 3, 1, 29.9),
  (90, 5, 2, 64.9),
  (90, 12, 2, 19.9),
  (91, 26, 1, 12.9),
  (92, 2, 1, 32.5),
  (92, 9, 1, 139.9),
  (93, 22, 1, 89.9),
  (94, 7, 1, 49.9),
  (94, 9, 1, 139.9),
  (95, 7, 1, 49.9),
  (96, 4, 1, 39.9),
  (96, 7, 1, 49.9),
  (96, 14, 2, 17.9),
  (96, 28, 2, 42.9),
  (97, 7, 1, 49.9),
  (97, 14, 3, 17.9),
  (98, 6, 1, 27.5),
  (99, 2, 1, 32.5),
  (99, 6, 1, 27.5),
  (99, 16, 1, 14.9),
  (100, 16, 2, 14.9),
  (100, 22, 2, 89.9),
  (101, 3, 1, 29.9),
  (101, 5, 2, 64.9),
  (101, 16, 1, 14.9),
  (102, 12, 1, 19.9),
  (102, 23, 1, 24.9),
  (103, 9, 1, 139.9),
  (104, 28, 1, 42.9),
  (105, 12, 2, 19.9),
  (106, 16, 1, 14.9),
  (107, 10, 1, 94.9),
  (107, 23, 1, 24.9),
  (108, 3, 1, 29.9),
  (108, 4, 1, 39.9),
  (108, 13, 1, 54.9),
  (109, 6, 1, 27.5),
  (109, 10, 1, 94.9),
  (109, 12, 1, 19.9),
  (110, 4, 1, 39.9),
  (110, 12, 1, 19.9),
  (110, 27, 1, 22.9),
  (111, 2, 3, 32.5),
  (111, 19, 1, 489.0),
  (112, 28, 1, 42.9),
  (113, 1, 2, 24.9),
  (114, 7, 1, 47.4),
  (115, 3, 1, 28.4),
  (115, 9, 1, 132.91),
  (115, 12, 3, 18.9),
  (115, 23, 1, 23.65),
  (116, 10, 2, 94.9),
  (116, 12, 1, 19.9),
  (116, 14, 1, 17.9),
  (117, 2, 3, 32.5),
  (117, 14, 1, 17.9),
  (118, 7, 1, 49.9),
  (119, 6, 2, 27.5),
  (119, 10, 2, 94.9),
  (120, 4, 2, 39.9),
  (121, 7, 1, 49.9),
  (121, 16, 1, 14.9),
  (122, 14, 1, 17.9),
  (122, 19, 1, 489.0),
  (123, 1, 1, 24.9),
  (123, 26, 1, 12.9),
  (124, 26, 1, 12.9),
  (125, 8, 1, 113.91),
  (125, 24, 1, 20.8),
  (126, 16, 1, 14.9),
  (127, 12, 1, 19.9),
  (128, 6, 1, 27.5),
  (128, 23, 1, 24.9),
  (129, 12, 1, 19.9),
  (130, 14, 1, 17.9),
  (131, 6, 1, 27.5),
  (131, 12, 2, 19.9),
  (131, 13, 1, 54.9),
  (131, 15, 1, 189.9);
INSERT INTO detalle_pedido (pedido_id_pedido, producto_id_producto, cantidad_pedido, precio_unitario) VALUES
  (132, 11, 1, 34.9),
  (133, 1, 1, 24.9),
  (133, 5, 2, 64.9),
  (133, 25, 1, 34.9),
  (134, 14, 3, 17.9),
  (135, 9, 1, 139.9),
  (135, 10, 1, 94.9),
  (136, 2, 2, 32.5),
  (136, 12, 2, 19.9),
  (137, 10, 1, 94.9),
  (138, 11, 1, 34.9),
  (139, 9, 1, 132.91),
  (139, 16, 1, 14.15),
  (140, 2, 2, 32.5),
  (140, 5, 1, 64.9),
  (140, 12, 1, 19.9),
  (141, 12, 1, 19.9),
  (142, 4, 2, 37.9),
  (142, 28, 1, 40.75),
  (143, 16, 1, 14.9),
  (144, 1, 2, 24.9),
  (144, 12, 1, 19.9),
  (145, 22, 1, 89.9),
  (146, 3, 1, 29.9),
  (147, 1, 3, 24.9),
  (147, 8, 1, 119.9),
  (148, 7, 1, 49.9),
  (149, 23, 2, 24.9),
  (150, 8, 1, 119.9),
  (151, 7, 1, 49.9),
  (151, 16, 1, 14.9),
  (152, 23, 1, 24.9),
  (153, 1, 1, 24.9),
  (154, 4, 1, 39.9),
  (154, 12, 1, 19.9),
  (155, 4, 1, 39.9),
  (155, 8, 1, 119.9),
  (155, 23, 2, 24.9);
