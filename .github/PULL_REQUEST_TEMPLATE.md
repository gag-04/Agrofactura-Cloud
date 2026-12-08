## Descripción del Pull Request

Describe de forma concisa los cambios introducidos en este Pull Request y el problema o requisito de hito que resuelven.

---

## Tipo de Cambio

Marca con una `x` las opciones aplicables conforme a la convención *Conventional Commits*:

- [ ] `feat`: Nueva funcionalidad o componente de infraestructura
- [ ] `fix`: Corrección de error o vulnerabilidad
- [ ] `docs`: Actualización de documentación técnica o memorias de hito
- [ ] `refactor`: Refactorización sin cambio de comportamiento
- [ ] `test`: Adición o actualización de pruebas unitarias/integración
- [ ] `ci`: Cambios en workflows de GitHub Actions o pipelines
- [ ] `chore`: Mantenimiento, dependencias o configuración del repositorio

---

## Historias de Usuario / Issues Relacionados

- Relacionado con: `#` / `US-XX`
- Milestone: `Hito X`

---

## Lista de Verificación de Calidad y Seguridad

- [ ] El código cumple con los linters del proyecto (`ruff`, `hadolint`, `terraform fmt` / `tflint`).
- [ ] Las pruebas unitarias, de integración o validaciones de infraestructura (`terraform validate`, `trivy config`) superan el 100% sin errores.
- [ ] No se incluyen credenciales, tokens, `.env`, archivos `.tfvars` ni claves privadas en los archivos modificados.
- [ ] Se respeta el principio de mínimo privilegio (contenedores `non-root`, reglas de firewall restringidas, cuentas de servicio dedicadas).
- [ ] La documentación pública (`README.md`, `docs/`) ha sido actualizada si aplica.

---

## Pruebas Realizadas y Evidencias

Detalla los comandos ejecutados, resultados de tests o capturas de verificación realizadas antes de solicitar la revisión.
