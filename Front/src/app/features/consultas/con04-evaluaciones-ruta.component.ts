import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatSelectModule } from '@angular/material/select';
import {
  Con04EvaluacionRuta,
  ConsultaService,
  RutaNombreResumen,
} from '../../core/services/consulta.service';
import { NotificationService } from '../../core/services/notification.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-con04-evaluaciones-ruta',
  imports: [MatButtonModule, MatIconModule, MatFormFieldModule, MatSelectModule, DataTableComponent],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">CON-04 · Evaluaciones de Ruta</h1>
          <p class="page-subtitle">
            Consulta reseñas, calificación y seguridad percibida de una ruta (con04_evaluaciones_ruta).
          </p>
        </div>
      </div>

      <div class="surface-card selector-bar">
        <mat-form-field appearance="outline" subscriptSizing="dynamic" class="ruta-select">
          <mat-label>Selecciona una ruta</mat-label>
          <mat-select [value]="rutaId()" (selectionChange)="rutaId.set($event.value)">
            @for (r of rutas(); track r.id_ruta) {
              <mat-option [value]="r.id_ruta">
                {{ r.nombre_ruta }} ({{ r.tipo }} · {{ r.nombre_estado }})
              </mat-option>
            }
          </mat-select>
        </mat-form-field>

        <button
          mat-flat-button
          color="primary"
          type="button"
          [disabled]="!rutaId() || loading()"
          (click)="consultar()"
        >
          <mat-icon>search</mat-icon>
          Consultar evaluaciones
        </button>
      </div>

      @if (evaluaciones().length > 0) {
        <div class="kpi-grid">
          <div class="surface-card kpi-card">
            <span class="kpi-label">Promedio de calificación</span>
            <span class="kpi-value">{{ promedio() }} / 5</span>
          </div>
          <div class="surface-card kpi-card">
            <span class="kpi-label">Total evaluaciones</span>
            <span class="kpi-value">{{ total() }}</span>
          </div>
        </div>
      }

      <app-data-table
        [data]="evaluaciones()"
        [columns]="columns"
        [loading]="loading()"
        [showActions]="false"
        searchPlaceholder="Buscar por visitante, código u opinión..."
        emptyMessage="No hay evaluaciones registradas para esta ruta."
      />
    </div>
  `,
  styles: [
    `
      .selector-bar {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 14px;
        padding: 16px;
      }

      .ruta-select {
        flex: 1;
        min-width: 260px;
      }

      .kpi-grid {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
        gap: 14px;
      }

      .kpi-card {
        display: flex;
        flex-direction: column;
        gap: 4px;
        padding: 16px 20px;
      }

      .kpi-label {
        font-size: 0.82rem;
        font-weight: 500;
        color: var(--rv-muted);
      }

      .kpi-value {
        font-size: 1.45rem;
        font-weight: 700;
        color: var(--rv-text);
      }
    `,
  ],
})
export class Con04EvaluacionesRutaComponent implements OnInit {
  private readonly consultaService = inject(ConsultaService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly rutas = signal<RutaNombreResumen[]>([]);
  readonly rutaId = signal<number | null>(null);
  readonly evaluaciones = signal<Con04EvaluacionRuta[]>([]);

  readonly promedio = computed(() => this.evaluaciones()[0]?.promedio_calificacion ?? 0);
  readonly total = computed(() => this.evaluaciones()[0]?.total_evaluaciones ?? 0);

  readonly columns: TableColumn<Con04EvaluacionRuta>[] = [
    { key: 'codigo_resena', label: 'Código' },
    { key: 'visitante', label: 'Visitante' },
    { key: 'calificacion', label: 'Calificación', type: 'number', align: 'center' },
    { key: 'seguridad', label: 'Seguridad', type: 'number', align: 'center' },
    { key: 'fecha_emision', label: 'Fecha', type: 'datetime' },
    { key: 'opinion', label: 'Opinión' },
  ];

  ngOnInit(): void {
    this.cargarRutas();
  }

  private async cargarRutas(): Promise<void> {
    try {
      const lista = await this.consultaService.listarRutas();
      this.rutas.set(lista);
      if (lista.length > 0 && !this.rutaId()) {
        this.rutaId.set(lista[0].id_ruta);
      }
    } catch (err) {
      this.notify.error(err);
    }
  }

  async consultar(): Promise<void> {
    const id = this.rutaId();
    if (!id) return;

    this.loading.set(true);
    try {
      const res = await this.consultaService.con04EvaluacionesRuta(id);
      this.evaluaciones.set(res);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }
}
