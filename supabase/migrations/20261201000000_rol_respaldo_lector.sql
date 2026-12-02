-- ============================================================================
-- Migración: usuario de solo lectura para los respaldos automáticos
-- Fecha: 2026-12-01 (aplicada en producción ese día)
--
-- Los respaldos semanales (repositorio privado Alerta-Ciudadana-Respaldos)
-- usan pg_dump nativo. En lugar de la contraseña de `postgres` (permisos
-- totales) se conectan con este usuario, que SOLO puede leer `public`:
--   - LOGIN y BYPASSRLS: pg_dump necesita leer todas las filas aunque haya RLS.
--   - SELECT en tablas y secuencias de public (y en las futuras).
--   - Sesiones de solo lectura por defecto y tiempo máximo de 15 min.
--   - Sin INSERT/UPDATE/DELETE, sin superusuario, sin CREATEROLE.
--
-- La CONTRASEÑA no está aquí: se fija aparte con
--   ALTER ROLE respaldo_lector PASSWORD '...';
-- y se guarda solo como secreto PROD_DB_PASSWORD del repositorio de respaldos.
-- En entornos locales el rol se crea sin contraseña (no puede iniciar sesión).
--
-- Reversión:
--   REVOKE ALL ON ALL TABLES IN SCHEMA public FROM respaldo_lector;
--   REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM respaldo_lector;
--   ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE SELECT ON TABLES FROM respaldo_lector;
--   ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE SELECT ON SEQUENCES FROM respaldo_lector;
--   REVOKE USAGE ON SCHEMA public FROM respaldo_lector;
--   DROP ROLE respaldo_lector;
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'respaldo_lector') THEN
    CREATE ROLE respaldo_lector LOGIN BYPASSRLS;
  END IF;
END $$;

ALTER ROLE respaldo_lector SET default_transaction_read_only = on;
ALTER ROLE respaldo_lector SET statement_timeout = '15min';

GRANT USAGE ON SCHEMA public TO respaldo_lector;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO respaldo_lector;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO respaldo_lector;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT SELECT ON TABLES TO respaldo_lector;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT SELECT ON SEQUENCES TO respaldo_lector;
