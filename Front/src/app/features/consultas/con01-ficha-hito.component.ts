import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatChipsModule } from '@angular/material/chips';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import {
  Con01Evento,
  Con01FichaHito,
  Con01Horario,
  Con01Ruta,
  ConsultaService,
} from '../../core/services/consulta.service';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

const DIAS_MAP: Record<number, string> = {
  1: 'Lunes',
  2: 'Martes',
  3: 'Miércoles',
  4: 'Jueves',
  5: 'Viernes',
  6: 'Sábado',
  7: 'Domingo',
};

@Component({
  selector: 'app-con01-ficha-hito',
  imports: [
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatSelectModule,
    MatChipsModule,
    MatProgressBarModule,
    DataTableComponent,
  ],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">CON-01 · Ficha de Hito</h1>
          <p class="page-subtitle">
            Información detallada del hito, categorías, horarios, eventos y rutas que lo incluyen
            (con01_ficha_hito).
          </p>
        </div>
      </div>

      <div class="surface-card selector-bar">
        <mat-form-field appearance="outline" subscriptSizing="dynamic" class="hito-select">
          <mat-label>Selecciona un hito turístico</mat-label>
          <mat-select [value]="hitoId()" (selectionChange)="hitoId.set($event.value)">
            @for (h of hitos(); track h.id_hito) {
              <mat-option [value]="h.id_hito">
                {{ h.nombre_hito }} ({{ h.nombre_estado }} · {{ h.nombre_municipio }})
              </mat-option>
            }
          </mat-select>
        </mat-form-field>

        <button
          mat-flat-button
          color="primary"
          type="button"
          [disabled]="!hitoId() || loading()"
          (click)="consultar()"
        >
          <mat-icon>search</mat-icon>
          Consultar ficha
        </button>
      </div>

      @if (loading()) {
        <mat-progress-bar mode="indeterminate" />
      }

      @if (ficha(); as f) {
        <div class="surface-card ficha-header">
          <div class="ficha-title-row">
            <div>
              <h2>{{ f.nombre_hito }}</h2>
              <p class="ficha-loc">
                {{ f.nombre_estado }} &rsaquo; {{ f.nombre_municipio }} &rsaquo;
                {{ f.nombre_parroquia }}
              </p>
            </div>
            <div class="ficha-badges">
              <span class="chip-pill">{{ f.estado_operativo }}</span>
              <span class="chip-pill">Conservación: {{ f.estado_conservacion }}</span>
              <span class="chip-pill">Libre acceso: {{ f.libre_acceso ? 'Sí' : 'No' }}</span>
            </div>
          </div>

          <div class="coords-row">
            <span><strong>Latitud:</strong> {{ f.latitud }}</span>
            <span><strong>Longitud:</strong> {{ f.longitud }}</span>
            <span><strong>Elevación:</strong> {{ f.elevacion }} m</span>
            <span>
              <strong>Altura estructura:</strong>
              {{ f.altura_estructura !== null ? f.altura_estructura + ' m' : 'N/A' }}
            </span>
          </div>

          <div class="cats-row">
            <span class="cats-label">Categorías:</span>
            @if (f.categorias.length === 0) {
              <span class="muted">Sin categorías</span>
            } @else {
              <mat-chip-set>
                @for (cat of f.categorias; track cat) {
                  <mat-chip>{{ cat }}</mat-chip>
                }
              </mat-chip-set>
            }
          </div>
        </div>

        <section class="sub-section">
          <h3>Horarios de visita</h3>
          <app-data-table
            [data]="f.horarios"
            [columns]="horariosCols"
            [showActions]="false"
            [pageSize]="5"
            emptyMessage="Este hito no tiene horarios registrados."
          />
        </section>

        <section class="sub-section">
          <h3>Rutas que incluyen este hito</h3>
          <app-data-table
            [data]="f.rutas"
            [columns]="rutasCols"
            [showActions]="false"
            [pageSize]="5"
            emptyMessage="Ninguna ruta incluye este hito."
          />
        </section>

        <section class="sub-section">
          <h3>Eventos temporales</h3>
          <app-data-table
            [data]="f.eventos"
            [columns]="eventosCols"
            [showActions]="false"
            [pageSize]="5"
            emptyMessage="Este hito no tiene eventos temporales registrados."
          />
        </section>
      }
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

      .hito-select {
        flex: 1;
        min-width: 260px;
      }

      .ficha-header {
        display: flex;
        flex-direction: column;
        gap: 14px;
      }

      .ficha-title-row {
        display: flex;
        flex-wrap: wrap;
        justify-content: space-between;
        align-items: flex-start;
        gap: 12px;

        h2 {
          margin: 0;
          font-size: 1.3rem;
          font-weight: 700;
        }
      }

      .ficha-loc {
        margin: 4px 0 0;
        color: var(--rv-muted);
        font-size: 0.9rem;
      }

      .ficha-badges {
        display: flex;
        flex-wrap: wrap;
        gap: 8px;
      }

      .chip-pill {
        padding: 4px 12px;
        border-radius: 999px;
        background: var(--rv-primary-soft);
        color: var(--rv-primary);
        font-size: 0.8rem;
        font-weight: 600;
      }

      .coords-row {
        display: flex;
        flex-wrap: wrap;
        gap: 18px;
        font-size: 0.9rem;
        color: var(--rv-text);
      }

      .cats-row {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 10px;
      }

      .cats-label {
        font-weight: 600;
        font-size: 0.9rem;
      }

      .muted {
        color: var(--rv-muted);
      }

      .sub-section {
        display: flex;
        flex-direction: column;
        gap: 10px;

        h3 {
          margin: 0;
          font-size: 1.05rem;
          font-weight: 600;
        }
      }
    `,
  ],
})
export class Con01FichaHitoComponent implements OnInit {
  private readonly consultaService = inject(ConsultaService);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly hitos = signal<HitoVista[]>([]);
  readonly hitoId = signal<number | null>(null);
  readonly ficha = signal<Con01FichaHito | null>(null);

  readonly horariosCols: TableColumn<Con01Horario>[] = [
    { key: 'dia', label: 'Día', format: (r) => DIAS_MAP[r.dia] ?? `Día ${r.dia}` },
    { key: 'apertura', label: 'Apertura', format: (r) => r.apertura.slice(0, 5) },
    { key: 'cierre', label: 'Cierre', format: (r) => r.cierre.slice(0, 5) },
  ];

  readonly rutasCols: TableColumn<Con01Ruta>[] = [
    { key: 'posicion', label: 'Posición', type: 'number', align: 'center' },
    { key: 'nombre_ruta', label: 'Ruta' },
    { key: 'dificultad', label: 'Dificultad', type: 'badge' },
    { key: 'estado', label: 'Estado', type: 'badge' },
  ];

  readonly eventosCols: TableColumn<Con01Evento>[] = [
    { key: 'nombre', label: 'Evento' },
    { key: 'inicio', label: 'Desde', type: 'date' },
    { key: 'fin', label: 'Hasta', type: 'date' },
  ];

  ngOnInit(): void {
    this.cargarHitos();
  }

  private async cargarHitos(): Promise<void> {
    try {
      const lista = await this.hitoService.listar();
      this.hitos.set(lista);
      if (lista.length > 0 && !this.hitoId()) {
        this.hitoId.set(lista[0].id_hito);
      }
    } catch (err) {
      this.notify.error(err);
    }
  }

  async consultar(): Promise<void> {
    const id = this.hitoId();
    if (!id) return;

    this.loading.set(true);
    try {
      const res = await this.consultaService.con01FichaHito(id);
      this.ficha.set(res);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }
}
