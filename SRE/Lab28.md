## Lab S38 – Template de Postmortem y Análisis de Incidentes
> **Duración:** 60 minutos · **Objetivo:** Gestionar incidentes y aprender de fallos

### Ejercicio 4: Simulación - Incidente en devops-app

**Contexto:** Hoy a las 14:15, el dashboard de Grafana muestra que la disponibilidad bajó a 85%.
Los usuarios reportan errores 500. 
Comenzamos el proceso de incident response.

#### Paso 4.1: Documento de Incidente EN VIVO

Mientras ocurre (simulado), mantén este documento abierto:

```markdown
# INCIDENTE: Error 500 en devops-app - EN VIVO

## Estado ACTUAL
Hora: 14:15 UTC
Estado: 🔴 ACTIVO
Disponibilidad: 85% (SLO: 99.9%)
Error Budget impactado: 14.9 minutos
Usuarios afectados: 500+

## MTTR (Mean Time To Recover)
Inicio: 14:15
Tiempo transcurrido: 20 minutos
Estado: Investigando

## Acciones inmediatas en progreso
- [ ] Incident Commander designado: Maria (DevOps lead)
- [ ] Comprobar eventos en Kubernetes
- [ ] Revisar logs de la aplicación
- [ ] Evaluar rollback vs Fix forward
```

#### Paso 4.2: Timeline de Incidente

Registra eventos conforme suceden:

```markdown
# Timeline del Incidente

| Hora UTC | Evento | Responsable | Estado |
|----------|--------|------------|--------|
| 14:15 | Alerta Grafana: Disponibilidad < 90% | AlertManager | 🔔 Detectado |
| 14:16 | IC revisa dashboard de Prometheus | Maria | 🔍 Investigación |
| 14:17 | Revisa últimos 3 events de deploy | Maria | 🔍 En progreso |
| 14:18 | Encuentra que v2.3.1 se deployó hace 2 min | Maria | 📌 Causa probable |
| 14:19 | Inicia rollback con `kubectl rollout undo` | Carlos | ⏮️ Acción |
| 14:21 | Rollback completado, pod reiniciando | Carlos | ⌛ Verificación |
| 14:22 | Verifica Prometheus: disponibilidad sube a 99.5% | Maria | ✅ Verificado |
| 14:24 | Incidente resuelto, comunicado a Slack | Maria | ✅ CERRADO |

Duración total: 9 minutos
```

### Ejercicio 5: Postmortem Blameless Completo

**Después de que se resuelve el incidente (dentro de 48 horas), escribe el postmortem:**

```markdown
# POSTMORTEM: Deploy v2.3.1 causó Error 500

**Fecha:** 25 Septiembre 2026
**Duración:** 9 minutos (14:15 - 14:24 UTC)
**Impacto:** 500+ usuarios. API no respondía. Disponibilidad cayó a 85%.
**SLO impacto:** 9 minutos consumidos del error budget (disponibilidad 99.9%)
**Crítico?** No — aún bajo el SLO, pero se acerca

---

## Resumen Ejecutivo

A las 14:15, se deployó la versión v2.3.1 en producción. El nuevo código tenía un bug en la validación de inputs que causaba que 15% de los requests retornaran Error 500. El incidente fue detectado automáticamente por la alerta de Grafana. Se inició un rollback manual que completó en 6 minutos. El servicio se recuperó a 14:24.

**Lecciones aprendidas:**
1. No ejecutamos tests de carga antes de deploy a producción
2. No tenemos rollback automático: requiere intervención manual (tarda minutos)
3. No tenemos canary deployment: todo el tráfico va a la versión nueva sin validación

---

## Timeline Detallado

| Hora | Actor | Acción | Duración acumulada |
|------|-------|--------|-------------------|
| 14:15:00 | Pipeline CI | Deploy v2.3.1 en 1 réplica (Blue-Green) | 0:00 |
| 14:15:30 | Health check | 1er pod pasa health check | 0:30 |
| 14:15:45 | Load Balancer | Comienza a enviar tráfico a pod nuevo | 0:45 |
| 14:16:00 | Sistema | 1 de cada 7 requests → Error 500 | 1:45 |
| 14:16:15 | AlertManager | Dispara alerta: "Error rate > 5%" | 2:00 |
| 14:16:20 | Grafana | Ping a Slack: Alerta crítica | 2:05 |
| 14:16:30 | Maria (IC) | Recibe ping, abre Prometheus | 2:15 |
| 14:17:00 | Maria | Identifica tasa de error al 14% | 2:45 |
| 14:17:30 | Maria | Encuentra que v2.3.1 deployó hace 2 min | 3:15 |
| 14:18:00 | Carlos (SRE) | Inicia: `kubectl rollout undo deployment/devops-app -n staging` | 3:45 |
| 14:18:30 | Kubernetes | Rolling back: termina pods nuevos | 4:15 |
| 14:19:00 | Kubernetes | Lanza pods v2.3.0 anteriores | 4:45 |
| 14:19:30 | Kubernetes | Nuevos pods en estado Running | 5:15 |
| 14:20:00 | Load Balancer | Redirige tráfico a v2.3.0 | 5:45 |
| 14:21:00 | Maria | Verifica Prometheus: Error rate = 0% | 6:45 |
| 14:21:30 | Maria | Verifica disponibilidad: 99.5% ✅ | 7:15 |
| 14:22:00 | Maria | Publica en Slack: "Resuelto - rollback completado" | 7:45 |
| 14:24:00 | Fin | Incidente clasificado como CERRADO | 9:00 |

---

## Análisis de Causa Raíz (5 Whys)

**El servicio retornó Error 500 en la v2.3.1**

**¿Por qué?** Porque el nuevo código tenía un bug en la validación de inputs.

**¿Por qué no detectamos el bug?** Porque el pipeline de testing no ejecuta tests de carga que reproduzcan este patrón.

**¿Por qué no ejecutamos tests de carga?** Porque no fueron configurados en el pipeline — no es obligatorio.

**¿Por qué no es obligatorio en el pipeline?** Porque no había un requerimiento de QA para todos los deployments a staging.

**¿Por qué no existe ese requerimiento?** Porque no hay un estándar de calidad formal en nuestro ciclo de deploy.

**→ CAUSA RAÍZ: Falta de estándar de testing en el pipeline CI/CD**

---

## Acciones Correctivas

Estos cambios evitarán que esto vuelva a ocurrir:

| Acción Correctiva | Tipo | Responsable | Fecha límite | Prioridad |
|-------------------|------|-------------|--------------|-----------|
| Agregar tests de carga al pipeline CI | Preventiva | @QA Team | 2026-10-02 | P1 |
| Configurar canary deployment (5% tráfico inicial) | Preventiva | @DevOps | 2026-10-05 | P1 |
| Implementar rollback automático si error rate > 10% | Preventiva | @DevOps | 2026-10-15 | P2 |
| Revisar todos los tests unitarios de validación | Correctiva | @Dev Lead | 2026-10-01 | P1 |
| Documentar criterios de QA before-deploy checklist | Preventiva | @QA Lead | 2026-10-03 | P2 |

---

## Lo que funcionó bien

✅ **Alerta automática en Grafana**
   - Se detectó el problema en 1-2 minutos
   - Sin alerta, el impacto hubiera sido horas

✅ **Rollback rápido con Kubernetes**
   - kubectl rollout undo completó en 6 minutos
   - Sin Kubernetes, hubiera requerido redeploy de VMs (2+ horas)

✅ **Incident Commander designado**
   - Maria coordinó clara y rápidamente
   - Las acciones fueron decisivas sin pánico

---

## Lo que podría mejorar

⚠️ **Tiempo de detection a resolution: 9 minutos**
   - Objetivo: < 5 minutos (con rollback automático: 1-2 minutos)
   - Acción: Implementar rollback automático por error rate

⚠️ **No tenemos canary deployment**
   - Hoy: 100% del tráfico a la versión nueva sin validación
   - Mejor: Enviar 5% tráfico primero, esperar 5 min, luego 100%

⚠️ **No hay tests de carga en pipeline**
   - Este bug hubiera sido detectado en staging antes de prod
   - Acción: Agregar load tests al PR validation

⚠️ **Communication delay de 2 minutos**
   - Pasaron 2 minutos entre detección y que el IC lo supiera
   - Acción: Enviar PagerDuty además de Slack para alertas P1

---

## Métricas post-incidente

**Before (antes de acciones correctivas):**
- MTTR (Mean Time To Recover): 9 minutos
- Error Budget consumido por deploy: 0.2% promedio
- Rollback: 100% manual

**After (después de acciones correctivas):**
- MTTR objetivo: < 2 minutos (rollback automático)
- Error Budget consumido por deploy: < 0.05% (canary)
- Rollback: 100% automático por SLI

---

## Próximos pasos

- [ ] Revisar este postmortem en reunión de equipo (30 min)
- [ ] Priorizar acciones correctivas P1 (esta semana)
- [ ] Implementar canary deployment (próxima semana)
- [ ] Re-evaluar SLO en la siguiente incident review (30 Oct)

```

### Ejercicio 6: Escribir tu propio postmortem

**Tu turno:** Escribe un postmortem simulado para la aplicación devops-app.

Escenario: "Hoy a las 10:00, la memoria de los pods devops-app comenzó a crecer lentamente. A las 11:30 el pod consumía 100% de su límite y fue terminado. Kubernetes creó uno nuevo. Los usuarios experimentaron 2 minutos de latencia alta mientras el nuevo pod arrancaba."

**Tu análisis:**
```markdown
# POSTMORTEM: OOM (Out of Memory) en devops-app

Completa con:
1. Timeline: desde 10:00 hasta 11:35
2. Causa Raíz con 5 Whys
3. 3 acciones correctivas específicas
4. Lo que funcionó bien
5. Lo que podría mejorar

(Usa el template anterior como guía)
```

## Lab S38 – Template de Postmortem
```markdown
# Postmortem: [Nombre del Incidente]
**Fecha:** 30/11/2026
**Duración:** 95 minutos
**Impacto:** [2 usuarios afectados, Y% del tráfico impactado]
**SLO impacto:** [2 minutos del error budget consumidos]

## Resumen Ejecutivo
[A las 10:00, el consumo de memoria de los Pods de devops-app comenzó a aumentar progresivamente. A las 11:30, uno de los Pods alcanzó el 100% de su límite de memoria y fue terminado por el sistema operativo debido a un evento OOMKilled. Kubernetes detectó la falla y creó un nuevo Pod para mantener el número de réplicas deseado. Durante el arranque del nuevo Pod, los usuarios experimentaron 2 minutos de latencia alta. A las 11:35, se documentó el cierre del incidente.  ]

## Timeline
| Hora | Evento |
|---|---|
| 10:00 | Se detecta el incremento progresivo del consumo de memoria en los Pods de devops-app. |
| 10:30 | El consumo de memoria continúa aumentando. Se realiza seguimiento de las métricas. |
| 11:00 | Se observa un consumo elevado de memoria y se mantiene el monitoreo del servicio. |
| 11:30 | Uno de los Pods alcanza el 100% de su límite de memoria y es terminado por OOMKilled. |
| 11:31 | Kubernetes detecta la terminación y comienza a crear un nuevo Pod. |
| 11:32 |Los usuarios experimentan aproximadamente 2 minutos de latencia alta mientras el nuevo Pod inicia.  |
| 11:34 | El nuevo Pod comienza a atender solicitudes y el servicio recupera su comportamiento esperado. |
| 11:31 | Se registra el cierre del incidente. |

## Causa Raíz (5 Whys)
**El servicio retornó Error 500 en la v2.3.1**

**¿Por qué fallo el pod?** Porque alcanzó el límite de memoria configurado y fue terminado por el sistema operativo mediante un evento OOMKilled.

**¿Por qué supero el limite de memoria?** Porque el consumo de memoria de la aplicación aumentó progresivamente desde las 10:00 hasta las 11:30.

**¿Por qué el consumo de memoria aumentaba continuamente?** PUna posible causa es una fuga de memoria o una gestión ineficiente de los recursos utilizados por la aplicación. Se requiere analizar el comportamiento del proceso para confirmarlo.

**¿Por qué el proceso no detenia su crecimiento?** Porque las alertas y mecanismos de monitoreo no detectaron o no permitieron atender oportunamente el crecimiento anormal de memoria.

**¿Por qué Kubernetes no pudo evitar que el problema se repitiiera?** Porque el nuevo Pod necesitó tiempo para iniciar y estar disponible para atender las solicitudes de los usuarios.

**→ CAUSA RAÍZ: **→ CAUSA RAÍZ: El crecimiento anormal del consumo de memoria provocó que un Pod superara su límite configurado. La causa interna del crecimiento debe confirmarse mediante análisis de la aplicación y sus métricas.**

## Acciones Correctivas
| Acción | Responsable | Fecha límite |
|Revisar el código para identificar asignaciones de memoria innecesarias y posibles fugas.| fugas.

Desarrollo|01/dic|
| Definir requests y limits de memoria adecuados para cada aplicación. | DevOps | 03/dic |
| Implementar monitoreo para detectar reinicios frecuentes y estados CrashLoopBackOff. | @devops | 04/dic |

## Aprendizajes
- Los límites de memoria permitieron contener el consumo excesivo del contenedor.

- Kubernetes detectó la terminación y ejecutó los reinicios configurados.

- Los comandos kubectl describe pod y kubectl get pods -w permitieron identificar y observar el comportamiento.

- Se logró detener la prueba mediante el escalado del Deployment a cero réplicas.

```
Checkpoint :
Postmortem completo con 5 Whys y acciones correctivas