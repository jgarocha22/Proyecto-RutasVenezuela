import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatSelectModule } from '@angular/material/select';
import { NotificationService } from '../../core/services/notification.service';
import { PdfColumn, PdfExportService } from '../../core/services/pdf-export.service';
import { Rep01AfluenciaHito, ReporteService } from '../../core/services/reporte.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-rep01-afluencia-hito',
  imports: [MatButtonModule, MatIconModule, MatFormFieldModule, MatSelectModule, DataTableComponent],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">REP-01 · Afluencia por Hito</h1>
          <p class="page-subtitle">
            Ranking de hitos por volumen de visitas y visitantes distintos (rep01_afluencia_hito).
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
      </div>

      <div class="kpi-grid">
        <div class="surface-card kpi-card">
          <span class="kpi-label">Total de visitas</span>
          <span class="kpi-value">{{ totalVisitas() }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Hitos en el reporte</span>
          <span class="kpi-value">{{ datosFiltrados().length }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Hito más visitado</span>
          <span class="kpi-value kpi-value--text">{{ hitoMasVisitado() }}</span>
        </div>
      </div>

      <app-data-table
        [data]="datosFiltrados()"
        [columns]="columns"
        [loading]="loading()"
        [showActions]="false"
        searchPlaceholder="Buscar hito, estado o municipio..."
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
        min-width: 220px;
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

        &--text {
          font-size: 1.1rem;
        }
      }
    `,
  ],
})
export class Rep01AfluenciaHitoComponent implements OnInit {
  private readonly reporteService = inject(ReporteService);
  private readonly pdfService = inject(PdfExportService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly registros = signal<Rep01AfluenciaHito[]>([]);
  readonly estadoFiltro = signal('');
  readonly municipioFiltro = signal('');
  readonly filasExportables = signal<Rep01AfluenciaHito[]>([]);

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
    return this.registros().filter(
      (r) => (!est || r.nombre_estado === est) && (!mun || r.nombre_municipio === mun),
    );
  });

  readonly totalVisitas = computed(() =>
    this.datosFiltrados().reduce((acc, r) => acc + Number(r.total_visitas ?? 0), 0),
  );

  readonly hitoMasVisitado = computed(() => {
    const sorted = [...this.datosFiltrados()].sort((a, b) => b.total_visitas - a.total_visitas);
    return sorted[0]?.nombre_hito ?? '—';
  });

  readonly columns: TableColumn<Rep01AfluenciaHito>[] = [
    { key: 'posicion', label: 'Posición', type: 'number', align: 'center' },
    { key: 'nombre_hito', label: 'Hito turístico' },
    { key: 'nombre_estado', label: 'Estado' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'total_visitas', label: 'Total visitas', type: 'number', align: 'right' },
    { key: 'visitantes_distintos', label: 'Visitantes distintos', type: 'number', align: 'right' },
    { key: 'ultima_visita', label: 'Última visita', type: 'datetime' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const data = await this.reporteService.rep01AfluenciaHito();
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
    const pdfCols: PdfColumn<Rep01AfluenciaHito>[] = [
      { header: '#', value: (r) => r.posicion },
      { header: 'Hito', value: (r) => r.nombre_hito },
      { header: 'Estado', value: (r) => r.nombre_estado },
      { header: 'Municipio', value: (r) => r.nombre_municipio },
      { header: 'Total visitas', value: (r) => r.total_visitas },
      { header: 'Visitantes distintos', value: (r) => r.visitantes_distintos },
      {
        header: 'Última visita',
        value: (r) => (r.ultima_visita ? new Date(r.ultima_visita).toLocaleString('es-VE') : '—'),
      },
    ];

    this.pdfService.exportarTabla(
      'REP-01 · Afluencia por Hito',
      'Fuente: rep01_afluencia_hito',
      pdfCols,
      this.filasExportables(),
      'REP-01_Afluencia_Hitos.pdf',
    );
  }
}
