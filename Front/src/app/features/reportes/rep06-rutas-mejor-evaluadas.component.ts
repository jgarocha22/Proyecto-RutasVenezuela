import { DecimalPipe } from '@angular/common';
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatSelectModule } from '@angular/material/select';
import { NotificationService } from '../../core/services/notification.service';
import { PdfColumn, PdfExportService } from '../../core/services/pdf-export.service';
import { Rep06RutaMejorEvaluada, ReporteService } from '../../core/services/reporte.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-rep06-rutas-mejor-evaluadas',
  imports: [
    DecimalPipe,
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatSelectModule,
    DataTableComponent,
  ],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">REP-06 · Rutas Mejor Evaluadas</h1>
          <p class="page-subtitle">
            Ranking de rutas por calificación y seguridad percibida por municipio
            (rep06_rutas_mejor_evaluadas).
          </p>
        </div>

        <div class="page-actions no-print">
          <button mat-stroked-button type="button" (click)="cargar()" [disabled]="loading()">
            <mat-icon>refresh</mat-icon>
            Actualizar
          </button>
          <button
            mat-stroked-button
            type="button"
            (click)="imprimir()"
            [disabled]="filasExportables().length === 0"
          >
            <mat-icon>print</mat-icon>
            Imprimir
          </button>
          <button
            mat-flat-button
            color="primary"
            type="button"
            (click)="exportarPdf()"
            [disabled]="filasExportables().length === 0"
          >
            <mat-icon>picture_as_pdf</mat-icon>
            Exportar PDF
          </button>
        </div>
      </div>

      <div class="surface-card filters-bar no-print">
        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Estado</mat-label>
          <mat-select [value]="estadoFiltro()" (selectionChange)="onEstadoChange($event.value)">
            <mat-option value="">Todos</mat-option>
            @for (est of estados(); track est) {
              <mat-option [value]="est">{{ est }}</mat-option>
            }
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Municipio</mat-label>
          <mat-select [value]="municipioFiltro()" (selectionChange)="municipioFiltro.set($event.value)">
            <mat-option value="">Todos</mat-option>
            @for (mun of municipios(); track mun) {
              <mat-option [value]="mun">{{ mun }}</mat-option>
            }
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Tipo de ruta</mat-label>
          <mat-select [value]="tipoFiltro()" (selectionChange)="tipoFiltro.set($event.value)">
            <mat-option value="">Todos</mat-option>
            <mat-option value="fija">Fija</mat-option>
            <mat-option value="dinamica">Dinámica</mat-option>
          </mat-select>
        </mat-form-field>
      </div>

      <div class="kpi-grid">
        <div class="surface-card kpi-card">
          <span class="kpi-label">Rutas evaluadas</span>
          <span class="kpi-value">{{ datosFiltrados().length }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Calificación media</span>
          <span class="kpi-value">{{ calificacionMedia() | number: '1.2-2' }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Total evaluaciones</span>
          <span class="kpi-value">{{ totalEvaluaciones() }}</span>
        </div>
      </div>

      <app-data-table
        [data]="datosFiltrados()"
        [columns]="columns"
        [loading]="loading()"
        [showActions]="false"
        searchPlaceholder="Buscar ruta, estado, municipio o tipo..."
        (filteredDataChange)="filasExportables.set($event)"
      />
    </div>
  `,
  styles: [
    `
      .filters-bar {
        display: flex;
        flex-wrap: wrap;
        gap: 14px;
        padding: 14px 16px;
      }

      .filters-bar mat-form-field {
        min-width: 200px;
      }

      .kpi-grid {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(190px, 1fr));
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
export class Rep06RutasMejorEvaluadasComponent implements OnInit {
  private readonly reporteService = inject(ReporteService);
  private readonly pdfService = inject(PdfExportService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly registros = signal<Rep06RutaMejorEvaluada[]>([]);
  readonly estadoFiltro = signal('');
  readonly municipioFiltro = signal('');
  readonly tipoFiltro = signal('');
  readonly filasExportables = signal<Rep06RutaMejorEvaluada[]>([]);

  readonly estados = computed(() =>
    Array.from(new Set(this.registros().map((r) => r.nombre_estado))).sort(),
  );

  readonly municipios = computed(() => {
    const est = this.estadoFiltro();
    return Array.from(
      new Set(
        this.registros()
          .filter((r) => !est || r.nombre_estado === est)
          .map((r) => r.nombre_municipio),
      ),
    ).sort();
  });

  readonly datosFiltrados = computed(() => {
    const est = this.estadoFiltro();
    const mun = this.municipioFiltro();
    const tipo = this.tipoFiltro();
    return this.registros().filter(
      (r) =>
        (!est || r.nombre_estado === est) &&
        (!mun || r.nombre_municipio === mun) &&
        (!tipo || r.tipo === tipo),
    );
  });

  readonly totalEvaluaciones = computed(() =>
    this.datosFiltrados().reduce((acc, r) => acc + Number(r.total_evaluaciones ?? 0), 0),
  );

  readonly calificacionMedia = computed(() => {
    const rows = this.datosFiltrados();
    if (rows.length === 0) return 0;
    const sum = rows.reduce((acc, r) => acc + Number(r.calificacion_promedio ?? 0), 0);
    return sum / rows.length;
  });

  readonly columns: TableColumn<Rep06RutaMejorEvaluada>[] = [
    { key: 'posicion_municipio', label: 'Pos. Municipio', type: 'number', align: 'center' },
    { key: 'nombre_ruta', label: 'Ruta' },
    { key: 'tipo', label: 'Tipo', type: 'badge' },
    { key: 'nombre_estado', label: 'Estado' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'calificacion_promedio', label: 'Calificación prom.', type: 'number', align: 'right' },
    { key: 'seguridad_promedio', label: 'Seguridad prom.', type: 'number', align: 'right' },
    { key: 'total_evaluaciones', label: 'Evaluaciones', type: 'number', align: 'right' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const data = await this.reporteService.rep06RutasMejorEvaluadas();
      this.registros.set(data);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  onEstadoChange(estado: string): void {
    this.estadoFiltro.set(estado);
    this.municipioFiltro.set('');
  }

  imprimir(): void {
    window.print();
  }

  exportarPdf(): void {
    const pdfCols: PdfColumn<Rep06RutaMejorEvaluada>[] = [
      { header: '#', value: (r) => r.posicion_municipio },
      { header: 'Ruta', value: (r) => r.nombre_ruta },
      { header: 'Tipo', value: (r) => r.tipo },
      { header: 'Estado', value: (r) => r.nombre_estado },
      { header: 'Municipio', value: (r) => r.nombre_municipio },
      { header: 'Calif. prom.', value: (r) => Number(r.calificacion_promedio).toFixed(2) },
      { header: 'Seguridad prom.', value: (r) => Number(r.seguridad_promedio).toFixed(2) },
      { header: 'Evaluaciones', value: (r) => r.total_evaluaciones },
    ];

    this.pdfService.exportarTabla(
      'REP-06 · Rutas Mejor Evaluadas',
      'Fuente: rep06_rutas_mejor_evaluadas',
      pdfCols,
      this.filasExportables(),
      'REP-06_Rutas_Mejor_Evaluadas.pdf',
    );
  }
}
