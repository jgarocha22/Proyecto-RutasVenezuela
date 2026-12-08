import {
  Component,
  OnInit,
  inject,
  signal,
  computed,
} from '@angular/core';

import { DatePipe } from '@angular/common';

import {
  FormBuilder,
  ReactiveFormsModule,
  Validators,
} from '@angular/forms';

import { MatButtonModule } from '@angular/material/button';
import { MatChipsModule } from '@angular/material/chips';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';

import {
  ConsultaService,
  VisitanteNivelResumen,
} from '../../core/services/consulta.service';

import {
  Fva03Service,
  RutaAlerta,
  NotificacionRuta,
  TipoDocumento,
} from '../../core/services/fva03.service';

import {
  NotificationService,
} from '../../core/services/notification.service';

@Component({
  selector: 'app-fva03-alertas-ruta',
  standalone: true,

  imports: [
    DatePipe,
    ReactiveFormsModule,
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatChipsModule,
    MatProgressBarModule,
  ],

  template: `
    <div class="page-container">

      <!-- ENCABEZADO -->

      <div class="page-header">
        <div class="page-header__titles">

          <h1 class="page-title">
            FVA-03 · Alertas por Ruta
          </h1>

          <p class="page-subtitle">
            Sigue rutas turísticas y recibe notificaciones
            sobre incidencias confirmadas que puedan
            afectar tus recorridos.
          </p>

        </div>
      </div>

      <!-- BUSCADOR DE VISITANTES -->

      <form
        [formGroup]="form"
        (ngSubmit)="consultar()"
        class="surface-card search-bar"
      >

        @if (visitantes().length > 0) {

          <mat-form-field
            appearance="outline"
            subscriptSizing="dynamic"
            class="preset-field"
          >

            <mat-label>
              Visitantes registrados (atajo)
            </mat-label>

            <mat-select
              [disabled]="ocupado()"
              (selectionChange)="seleccionarVisitante($event.value)"
            >

              @for (
                v of visitantes();
                track v.tipo_documento + v.numero_documento
              ) {

                <mat-option [value]="v">
                  {{ v.visitante }}
                  ({{ v.tipo_documento }} ·
                  {{ v.numero_documento }})
                </mat-option>

              }

            </mat-select>

          </mat-form-field>

        }

        <mat-form-field
          appearance="outline"
          subscriptSizing="dynamic"
        >

          <mat-label>Tipo documento</mat-label>

          <mat-select formControlName="tipo">

            <mat-option value="cedula">
              Cédula
            </mat-option>

            <mat-option value="pasaporte">
              Pasaporte
            </mat-option>

          </mat-select>

        </mat-form-field>

        <mat-form-field
          appearance="outline"
          subscriptSizing="dynamic"
        >

          <mat-label>Número de documento</mat-label>

          <input
            matInput
            formControlName="doc"
            placeholder="Ej. 12345678"
          />

          @if (form.controls.doc.hasError('required')) {

            <mat-error>
              El documento es obligatorio
            </mat-error>

          }

        </mat-form-field>

        <button
          mat-flat-button
          color="primary"
          type="submit"
          [disabled]="ocupado()"
        >

          <mat-icon>search</mat-icon>
          Consultar alertas

        </button>

      </form>

      <!-- BARRA DE CARGA -->

      @if (ocupado()) {
        <mat-progress-bar mode="indeterminate" />
      }

      @if (visitanteConsultado(); as visitante) {

        <div class="visitor-info">
          <mat-icon>person</mat-icon>

          <span>
            Visitante consultado:
            <strong>
              {{ visitante.tipo }} · {{ visitante.doc }}
            </strong>
          </span>
        </div>

        <!-- INDICADORES -->

        <div class="kpi-grid">

          <div class="surface-card kpi-card">

            <mat-icon class="kpi-icon">
              route
            </mat-icon>

            <span class="kpi-label">
              Rutas seguidas
            </span>

            <span class="kpi-value">
              {{ totalSeguidas() }}
            </span>

          </div>

          <div class="surface-card kpi-card">

            <mat-icon class="kpi-icon">
              notifications
            </mat-icon>

            <span class="kpi-label">
              Notificaciones recibidas
            </span>

            <span class="kpi-value">
              {{ notificaciones().length }}
            </span>

          </div>

          <div class="surface-card kpi-card">

            <mat-icon class="kpi-icon warning-icon">
              notifications_active
            </mat-icon>

            <span class="kpi-label">
              Alertas sin leer
            </span>

            <span class="kpi-value">
              {{ totalPendientes() }}
            </span>

          </div>

        </div>

        <!-- RUTAS TURISTICAS -->

        <div class="surface-card section-card">

          <div class="section-header">

            <div>
              <h3 class="card-title">
                Rutas turísticas
              </h3>

              <p class="muted">
                Selecciona las rutas sobre las que
                deseas recibir alertas.
              </p>
            </div>

            <mat-icon>map</mat-icon>

          </div>

          @if (rutas().length === 0) {

            <div class="empty-state">
              <mat-icon>explore_off</mat-icon>
              <p>No hay rutas disponibles.</p>
            </div>

          } @else {

            <div class="routes-list">

              @for (ruta of rutas(); track ruta.id_ruta) {

                <div class="route-item">

                  <div class="route-icon">
                    <mat-icon>route</mat-icon>
                  </div>

                  <div class="route-info">

                    <span class="route-name">
                      {{ ruta.nombre_ruta }}
                    </span>

                    <span class="muted">
                      {{ ruta.nombre_municipio }},
                      {{ ruta.nombre_estado }}
                    </span>

                    <mat-chip-set>

                      <mat-chip>
                        {{ ruta.tipo_ruta }}
                      </mat-chip>

                      @if (ruta.seguida) {

                        <mat-chip>
                          Siguiendo
                        </mat-chip>

                      }

                    </mat-chip-set>

                  </div>

                  @if (ruta.seguida) {

                    <button
                      mat-stroked-button
                      [disabled]="ocupado()"
                      (click)="cambiarSuscripcion(ruta)"
                    >

                      <mat-icon>
                        notifications_off
                      </mat-icon>

                      Dejar de seguir

                    </button>

                  } @else {

                    <button
                      mat-flat-button
                      color="primary"
                      [disabled]="ocupado()"
                      (click)="cambiarSuscripcion(ruta)"
                    >

                      <mat-icon>
                        notifications_active
                      </mat-icon>

                      Seguir ruta

                    </button>

                  }

                </div>

              }

            </div>

          }

        </div>

        <!-- NOTIFICACIONES -->

        <div class="surface-card section-card">

          <div class="section-header">

            <div>
              <h3 class="card-title">
                Mis notificaciones
              </h3>

              <p class="muted">
                Alertas generadas por incidencias
                confirmadas en tus rutas.
              </p>
            </div>

            <button
              mat-icon-button
              aria-label="Actualizar notificaciones"
              [disabled]="ocupado()"
              (click)="actualizar()"
            >
              <mat-icon>refresh</mat-icon>
            </button>

          </div>

          <!-- FILTROS -->

          <div class="filter-bar">

            <button
              mat-stroked-button
              [class.active-filter]="filtro() === 'todas'"
              (click)="filtro.set('todas')"
            >
              Todas
            </button>

            <button
              mat-stroked-button
              [class.active-filter]="filtro() === 'pendientes'"
              (click)="filtro.set('pendientes')"
            >
              Sin leer ({{ totalPendientes() }})
            </button>

            <button
              mat-stroked-button
              [class.active-filter]="filtro() === 'leidas'"
              (click)="filtro.set('leidas')"
            >
              Leídas
            </button>

            <button
              mat-button
              color="primary"
              class="mark-all"
              [disabled]="ocupado() || totalPendientes() === 0"
              (click)="marcarTodasLeidas()"
            >

              <mat-icon>done_all</mat-icon>
              Marcar todas como leídas

            </button>

          </div>

          @if (notificacionesFiltradas().length === 0) {

            <div class="empty-state">

              <mat-icon>
                notifications_none
              </mat-icon>

              <p>
                No hay notificaciones en esta categoría.
              </p>

            </div>

          } @else {

            <div class="notifications-list">

              @for (
                n of notificacionesFiltradas();
                track n.id_notificacion
              ) {

                <article
                  class="notification-item"
                  [class.unread]="!n.leida"
                >

                  <div
                    class="notification-icon"
                    [class.critical]="n.nivel_severidad === 'critico'"
                    [class.medium]="n.nivel_severidad === 'medio'"
                  >

                    <mat-icon>
                      warning
                    </mat-icon>

                  </div>

                  <div class="notification-content">

                    <div class="notification-heading">

                      <h4>
                        Incidencia #{{ n.numero_reporte }}
                      </h4>

                      @if (!n.leida) {

                        <span class="unread-dot"></span>

                      }

                    </div>

                    <div class="notification-meta">

                      <span
                        class="severity"
                        [class.severity-high]="n.nivel_severidad === 'critico'"
                        [class.severity-medium]="n.nivel_severidad === 'medio'"
                        [class.severity-low]="n.nivel_severidad === 'bajo'"
                      >

                        {{ severidadTexto(n.nivel_severidad) }}

                      </span>

                      <span class="muted">
                        {{ n.estado_operativo }}
                      </span>

                      <span class="muted">
                        {{ n.fecha_hora | date:'dd/MM/yyyy HH:mm' }}
                      </span>

                    </div>

                    <p class="notification-message">
                      {{ n.mensaje }}
                    </p>

                    @if (!n.leida) {

                      <button
                        mat-button
                        color="primary"
                        [disabled]="ocupado()"
                        (click)="marcarLeida(n)"
                      >

                        <mat-icon>done</mat-icon>
                        Marcar como leída

                      </button>

                    } @else {

                      <span class="read-label">

                        <mat-icon>done_all</mat-icon>
                        Leída

                      </span>

                    }

                  </div>

                </article>

              }

            </div>

          }

        </div>

      } @else if (!loading()) {

        <div class="surface-card empty-state initial-state">

          <mat-icon>
            notifications_none
          </mat-icon>

          <h3>Alertas por ruta</h3>

          <p>
            Selecciona un visitante y presiona
            Consultar alertas para comenzar.
          </p>

        </div>

      }

    </div>
  `,

  styles: [
    `
      .search-bar {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 14px;
        padding: 16px;
      }

      .preset-field {
        min-width: 260px;
        flex: 1.4;
      }

      .search-bar mat-form-field:not(.preset-field) {
        min-width: 170px;
        flex: 1;
      }

      .visitor-info {
        display: flex;
        align-items: center;
        gap: 8px;
        color: var(--rv-muted);
        font-size: 0.88rem;
        margin: 14px 0;
      }

      .kpi-grid {
        display: grid;
        grid-template-columns:
          repeat(auto-fit, minmax(180px, 1fr));
        gap: 14px;
        margin-bottom: 18px;
      }

      .kpi-card {
        display: flex;
        flex-direction: column;
        gap: 6px;
        padding: 18px 20px;
      }

      .kpi-icon {
        color: var(--rv-primary);
        margin-bottom: 4px;
      }

      .warning-icon {
        color: #d97706;
      }

      .kpi-label {
        font-size: 0.82rem;
        font-weight: 500;
        color: var(--rv-muted);
      }

      .kpi-value {
        font-size: 1.6rem;
        font-weight: 700;
        color: var(--rv-text);
      }

      .section-card {
        padding: 20px;
        margin-bottom: 18px;
      }

      .section-header {
        display: flex;
        align-items: center;
        justify-content: space-between;
        gap: 12px;
        margin-bottom: 18px;
      }

      .card-title {
        margin: 0 0 6px;
        font-size: 1.08rem;
        font-weight: 600;
        color: var(--rv-text);
      }

      .muted {
        margin: 0;
        color: var(--rv-muted);
        font-size: 0.88rem;
      }

      .routes-list {
        display: flex;
        flex-direction: column;
      }

      .route-item {
        display: flex;
        align-items: center;
        gap: 16px;
        padding: 16px 0;
        border-bottom: 1px solid
          var(--rv-border, #e5e7eb);
      }

      .route-item:last-child {
        border-bottom: none;
      }

      .route-icon {
        width: 46px;
        height: 46px;
        border-radius: 12px;
        display: flex;
        justify-content: center;
        align-items: center;
        color: var(--rv-primary);
        background: rgba(59, 130, 246, 0.10);
        flex-shrink: 0;
      }

      .route-info {
        display: flex;
        flex-direction: column;
        gap: 5px;
        flex: 1;
        min-width: 0;
      }

      .route-name {
        font-size: 1rem;
        font-weight: 600;
        color: var(--rv-text);
      }

      .filter-bar {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 8px;
        margin-bottom: 18px;
      }

      .active-filter {
        color: var(--rv-primary);
        border-color: var(--rv-primary);
      }

      .mark-all {
        margin-left: auto;
      }

      .notifications-list {
        display: flex;
        flex-direction: column;
        gap: 12px;
      }

      .notification-item {
        display: flex;
        align-items: flex-start;
        gap: 14px;
        padding: 16px;
        border: 1px solid
          var(--rv-border, #e5e7eb);
        border-radius: 10px;
      }

      .notification-item.unread {
        border-left: 4px solid var(--rv-primary);
        background: rgba(59, 130, 246, 0.045);
      }

      .notification-icon {
        width: 40px;
        height: 40px;
        display: flex;
        justify-content: center;
        align-items: center;
        border-radius: 10px;
        color: var(--rv-muted);
        background: rgba(100, 116, 139, 0.10);
        flex-shrink: 0;
      }

      .notification-icon.critical {
        background: rgba(220, 38, 38, 0.10);
        color: #dc2626;
      }

      .notification-icon.medium {
        background: rgba(217, 119, 6, 0.10);
        color: #d97706;
      }

      .notification-content {
        flex: 1;
        min-width: 0;
      }

      .notification-heading {
        display: flex;
        align-items: center;
        gap: 10px;
      }

      .notification-heading h4 {
        margin: 0 0 8px;
        font-weight: 600;
        font-size: 1rem;
        color: var(--rv-text);
      }

      .notification-meta {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 10px;
      }

      .severity {
        padding: 4px 9px;
        border-radius: 20px;
        font-size: 0.75rem;
        font-weight: 600;
      }

      .severity-high {
        color: #dc2626;
        background: rgba(220, 38, 38, 0.10);
      }

      .severity-medium {
        color: #b45309;
        background: rgba(217, 119, 6, 0.12);
      }

      .severity-low {
        color: #16a34a;
        background: rgba(22, 163, 74, 0.10);
      }

      .notification-message {
        margin: 12px 0 6px;
        font-size: 0.92rem;
        line-height: 1.5;
        color: var(--rv-text);
        overflow-wrap: anywhere;
      }

      .unread-dot {
        display: inline-block;
        width: 8px;
        height: 8px;
        background: var(--rv-primary);
        border-radius: 50%;
      }

      .read-label {
        display: flex;
        align-items: center;
        gap: 5px;
        color: var(--rv-muted);
        font-size: 0.82rem;
        margin-top: 8px;
      }

      .read-label mat-icon {
        font-size: 18px;
        width: 18px;
        height: 18px;
      }

      .empty-state {
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: center;
        text-align: center;
        padding: 32px 18px;
        color: var(--rv-muted);
      }

      .empty-state > mat-icon {
        width: 48px;
        height: 48px;
        font-size: 48px;
        opacity: 0.6;
      }

      .initial-state {
        margin-top: 18px;
      }

      @media (max-width: 650px) {

        .route-item {
          flex-wrap: wrap;
        }

        .route-item button {
          width: 100%;
        }

        .search-bar mat-form-field {
          min-width: 100% !important;
        }

        .search-bar button {
          width: 100%;
        }

        .mark-all {
          margin-left: 0;
        }

        .section-card {
          padding: 14px;
        }

      }
    `,
  ],
})

export class Fva03AlertasRutaComponent implements OnInit {

  private readonly fb = inject(FormBuilder);

  private readonly consultaService =
    inject(ConsultaService);

  private readonly fva03Service =
    inject(Fva03Service);

  private readonly notify =
    inject(NotificationService);

  readonly loading = signal(false);

  readonly procesando = signal(false);

  readonly ocupado = computed(
    () => this.loading() || this.procesando()
  );

  readonly visitantes =
    signal<VisitanteNivelResumen[]>([]);

  readonly rutas = signal<RutaAlerta[]>([]);

  readonly notificaciones =
    signal<NotificacionRuta[]>([]);

  readonly visitanteConsultado = signal<{
    tipo: TipoDocumento;
    doc: string;
  } | null>(null);

  readonly filtro = signal<
    'todas' | 'pendientes' | 'leidas'
  >('todas');

  readonly totalSeguidas = computed(
    () => this.rutas().filter(r => r.seguida).length
  );

  readonly totalPendientes = computed(
    () => this.notificaciones()
      .filter(n => !n.leida).length
  );

  readonly notificacionesFiltradas = computed(() => {

    const lista = this.notificaciones();

    switch (this.filtro()) {

      case 'pendientes':
        return lista.filter(n => !n.leida);

      case 'leidas':
        return lista.filter(n => n.leida);

      default:
        return lista;

    }

  });

  readonly form = this.fb.nonNullable.group({

    tipo: [
      'cedula' as TipoDocumento,
      [Validators.required],
    ],

    doc: ['', [Validators.required]],

  });

  ngOnInit(): void {
    void this.cargarVisitantes();
  }

  private async cargarVisitantes(): Promise<void> {

    try {

      const lista =
        await this.consultaService.listarVisitantes();

      this.visitantes.set(lista);

      if (
        lista.length > 0 &&
        !this.form.controls.doc.value &&
        !this.ocupado()
      ) {
        this.seleccionarVisitante(lista[0]);
      }

    } catch {
      // Se permite ingresar el documento manualmente.
    }

  }

  seleccionarVisitante(
    v: VisitanteNivelResumen
  ): void {

    if (this.ocupado()) return;

    this.form.patchValue({

      tipo: v.tipo_documento,
      doc: v.numero_documento,

    });

  }

  async consultar(): Promise<void> {

    if (this.ocupado()) return;

    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const datos = this.form.getRawValue();
    const tipo = datos.tipo;
    const doc = datos.doc.trim();

    if (!doc) {
      this.form.controls.doc.setErrors({
        required: true,
      });
      return;
    }

    this.loading.set(true);
    this.form.disable();

    // Evita mostrar datos de otro visitante
    // si la nueva consulta falla.

    this.visitanteConsultado.set(null);
    this.rutas.set([]);
    this.notificaciones.set([]);

    try {

      await this.cargarDatos(tipo, doc);

      this.visitanteConsultado.set({
        tipo,
        doc,
      });

      this.filtro.set('todas');

    } catch (err) {

      this.notify.error(err);

    } finally {

      this.form.enable();
      this.loading.set(false);

    }

  }

  private async cargarDatos(
    tipo: TipoDocumento,
    doc: string
  ): Promise<void> {

    const [rutas, notificaciones] =
      await Promise.all([

        this.fva03Service.listarRutas(tipo, doc),

        this.fva03Service.listarNotificaciones(
          tipo,
          doc
        ),

      ]);

    this.rutas.set(rutas);

    this.notificaciones.set(
      [...notificaciones].sort(
        (a, b) =>
          new Date(b.fecha_hora).getTime() -
          new Date(a.fecha_hora).getTime()
      )
    );

  }

  async actualizar(): Promise<void> {

    const visitante = this.visitanteConsultado();

    if (!visitante || this.ocupado()) return;

    this.loading.set(true);
    this.form.disable();

    try {

      await this.cargarDatos(
        visitante.tipo,
        visitante.doc
      );

    } catch (err) {

      this.notify.error(err);

    } finally {

      this.form.enable();
      this.loading.set(false);

    }

  }

  async cambiarSuscripcion(
    ruta: RutaAlerta
  ): Promise<void> {

    const visitante = this.visitanteConsultado();

    if (!visitante || this.ocupado()) return;

    this.procesando.set(true);
    this.form.disable();

    try {

      if (ruta.seguida) {

        await this.fva03Service.dejarDeSeguir(
          visitante.tipo,
          visitante.doc,
          ruta.id_ruta
        );

      } else {

        await this.fva03Service.seguirRuta(
          visitante.tipo,
          visitante.doc,
          ruta.id_ruta
        );

      }

      await this.cargarDatos(
        visitante.tipo,
        visitante.doc
      );

    } catch (err) {

      this.notify.error(err);

    } finally {

      this.form.enable();
      this.procesando.set(false);

    }

  }

  async marcarLeida(
    notificacion: NotificacionRuta
  ): Promise<void> {

    const visitante = this.visitanteConsultado();

    if (
      !visitante ||
      this.ocupado() ||
      notificacion.leida
    ) return;

    this.procesando.set(true);
    this.form.disable();

    try {

      await this.fva03Service.marcarLeida(
        visitante.tipo,
        visitante.doc,
        notificacion.id_notificacion
      );

      this.notificaciones.update(lista =>
        lista.map(n =>
          n.id_notificacion ===
          notificacion.id_notificacion

            ? { ...n, leida: true }
            : n
        )
      );

    } catch (err) {

      this.notify.error(err);

    } finally {

      this.form.enable();
      this.procesando.set(false);

    }

  }

  async marcarTodasLeidas(): Promise<void> {

    const visitante = this.visitanteConsultado();

    if (!visitante || this.ocupado()) return;

    if (this.totalPendientes() === 0) return;

    this.procesando.set(true);
    this.form.disable();

    try {

      await this.fva03Service.marcarTodasLeidas(
        visitante.tipo,
        visitante.doc
      );

      await this.cargarDatos(
        visitante.tipo,
        visitante.doc
      );

    } catch (err) {

      this.notify.error(err);

    } finally {

      this.form.enable();
      this.procesando.set(false);

    }

  }

  severidadTexto(
    severidad: string
  ): string {

    switch (severidad) {

      case 'critico':
        return 'Crítica';

      case 'medio':
        return 'Media';

      case 'bajo':
        return 'Baja';

      default:
        return severidad;

    }

  }

}
