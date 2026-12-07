import { CurrencyPipe } from '@angular/common';
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatSelectModule } from '@angular/material/select';
import { NotificationService } from '../../core/services/notification.service';
import { PdfColumn, PdfExportService } from '../../core/services/pdf-export.service';
import { Rep04ExperienciaGuia, ReporteService } from '../../core/services/reporte.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-rep04-experiencias-guia',
  imports: [
    CurrencyPipe,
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
          <h1 class="page-title">REP-04 · Experiencias del Guía</h1>
          <p class="page-subtitle">
            Sesiones, reservas, asistentes e ingresos por experiencia (rep04_experiencias_guia).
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
          <mat-label>RTN del guía</mat-label>
          <mat-select [value]="rtnFiltro()" (selectionChange)="rtnFiltro.set($event.value)">
            <mat-option value="">Todos</mat-option>
            @for (rtn of rtns(); track rtn) {
              <mat-option [value]="rtn">{{ rtn }}</mat-option>
            }
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Estado de experiencia</mat-label>
          <mat-select [value]="estadoFiltro()" (selectionChange)="estadoFiltro.set($event.value)">
            <mat-option value="">Todos</mat-option>
            <mat-option value="activa">Activa</mat-option>
            <mat-option value="desactivada">Desactivada</mat-option>
          </mat-select>
        </mat-form-field>
      </div>

      <div class="kpi-grid">
        <div class="surface-card kpi-card">
          <span class="kpi-label">Experiencias</span>
          <span class="kpi-value">{{ datosFiltrados().length }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Total reservados</span>
          <span class="kpi-value">{{ totalReservados() }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Total asistentes</span>
          <span class="kpi-value">{{ totalAsistentes() }}</span>
        </div>
        <div class="surface-card kpi-card">
          <span class="kpi-label">Ingresos totales</span>
          <span class="kpi-value">{{ totalIngresos() | currency: 'USD' : 'symbol' : '1.2-2' }}</span>
        </div>
      </div>

      <app-data-table
        [data]="datosFiltrados()"
        [columns]="columns"
        [loading]="loading()"
        [showActions]="false"
        searchPlaceholder="Buscar experiencia, RTN o licencia..."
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
export class Rep04ExperienciasGuiaComponent implements OnInit {
  private readonly reporteService = inject(ReporteService);
  private readonly pdfService = inject(PdfExportService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly registros = signal<Rep04ExperienciaGuia[]>([]);
  readonly rtnFiltro = signal('');
  readonly estadoFiltro = signal('');
  readonly filasExportables = signal<Rep04ExperienciaGuia[]>([]);

  readonly rtns = computed(() =>
    Array.from(new Set(this.registros().map((r) => r.registro_turistico_nacional))).sort(),
  );

  readonly datosFiltrados = computed(() => {
    const rtn = this.rtnFiltro();
    const est = this.estadoFiltro();
    return this.registros().filter(
      (r) =>
        (!rtn || r.registro_turistico_nacional === rtn) &&
        (!est || r.estado_experiencia === est),
    );
  });

  readonly totalReservados = computed(() =>
    this.datosFiltrados().reduce((acc, r) => acc + Number(r.reservados ?? 0), 0),
  );

  readonly totalAsistentes = computed(() =>
    this.datosFiltrados().reduce((acc, r) => acc + Number(r.asistentes ?? 0), 0),
  );

  readonly totalIngresos = computed(() =>
    this.datosFiltrados().reduce((acc, r) => acc + Number(r.ingresos ?? 0), 0),
  );

  readonly columns: TableColumn<Rep04ExperienciaGuia>[] = [
    { key: 'titulo_representativo', label: 'Experiencia' },
    { key: 'registro_turistico_nacional', label: 'RTN Guía' },
    { key: 'codigo_licencia', label: 'Licencia' },
    { key: 'estado_experiencia', label: 'Estado', type: 'badge' },
    { key: 'fecha_activacion', label: 'Activación', type: 'date' },
    { key: 'fecha_vencimiento', label: 'Vence', type: 'date' },
    { key: 'precio_total', label: 'Precio', type: 'currency', align: 'right' },
    { key: 'cupo_maximo', label: 'Cupo máx.', type: 'number', align: 'right' },
    { key: 'sesiones', label: 'Sesiones', type: 'number', align: 'right' },
    { key: 'reservados', label: 'Reservados', type: 'number', align: 'right' },
    { key: 'asistentes', label: 'Asistentes', type: 'number', align: 'right' },
    { key: 'ingresos', label: 'Ingresos', type: 'currency', align: 'right' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const data = await this.reporteService.rep04ExperienciasGuia();
      this.registros.set(data);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  imprimir(): void {
    window.print();
  }

  exportarPdf(): void {
    const pdfCols: PdfColumn<Rep04ExperienciaGuia>[] = [
      { header: 'Experiencia', value: (r) => r.titulo_representativo },
      { header: 'RTN', value: (r) => r.registro_turistico_nacional },
      { header: 'Licencia', value: (r) => r.codigo_licencia },
      { header: 'Estado', value: (r) => r.estado_experiencia },
      { header: 'Activación', value: (r) => r.fecha_activacion },
      { header: 'Vence', value: (r) => r.fecha_vencimiento },
      { header: 'Precio', value: (r) => `$ ${Number(r.precio_total).toFixed(2)}` },
      { header: 'Cupo', value: (r) => r.cupo_maximo },
      { header: 'Sesiones', value: (r) => r.sesiones },
      { header: 'Reservados', value: (r) => r.reservados },
      { header: 'Asistentes', value: (r) => r.asistentes },
      { header: 'Ingresos', value: (r) => `$ ${Number(r.ingresos).toFixed(2)}` },
    ];

    this.pdfService.exportarTabla(
      'REP-04 · Experiencias del Guía',
      'Fuente: rep04_experiencias_guia',
      pdfCols,
      this.filasExportables(),
      'REP-04_Experiencias_Guia.pdf',
    );
  }
}
