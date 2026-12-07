import { Component, OnInit, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { Con05Recurso3dCercano, ConsultaService } from '../../core/services/consulta.service';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-con05-recursos-3d',
  imports: [
    ReactiveFormsModule,
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    DataTableComponent,
  ],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">CON-05 · Recursos 3D Cercanos</h1>
          <p class="page-subtitle">
            Búsqueda espacial de puntos de anclaje 3D por latitud, longitud y radio en metros
            (con05_recursos_3d_cercanos).
          </p>
        </div>
      </div>

      <form [formGroup]="form" (ngSubmit)="buscar()" class="surface-card filters-bar">
        <mat-form-field appearance="outline" subscriptSizing="dynamic" class="quick-hito">
          <mat-label>Rellenar coords desde hito (opcional)</mat-label>
          <mat-select (selectionChange)="usarHito($event.value)">
            @for (h of hitos(); track h.id_hito) {
              <mat-option [value]="h">
                {{ h.nombre_hito }} ({{ h.latitud }}, {{ h.longitud }})
              </mat-option>
            }
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Latitud</mat-label>
          <input matInput type="number" step="0.000001" formControlName="lat" />
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Longitud</mat-label>
          <input matInput type="number" step="0.000001" formControlName="lon" />
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Radio (m)</mat-label>
          <input matInput type="number" step="10" formControlName="radio" />
        </mat-form-field>

        <button mat-flat-button color="primary" type="submit" [disabled]="loading()">
          <mat-icon>radar</mat-icon>
          Buscar cercanos
        </button>
      </form>

      <app-data-table
        [data]="resultados()"
        [columns]="columns"
        [loading]="loading()"
        [showActions]="false"
        searchPlaceholder="Filtrar por recurso 3D o hito..."
        emptyMessage="No hay recursos 3D dentro del radio indicado."
      />
    </div>
  `,
  styles: [
    `
      .filters-bar {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 14px;
        padding: 16px;
      }

      .quick-hito {
        min-width: 260px;
        flex: 1.4;
      }

      .filters-bar mat-form-field:not(.quick-hito) {
        min-width: 150px;
        flex: 1;
      }
    `,
  ],
})
export class Con05Recursos3dComponent implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly consultaService = inject(ConsultaService);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly hitos = signal<HitoVista[]>([]);
  readonly resultados = signal<Con05Recurso3dCercano[]>([]);

  readonly form = this.fb.group({
    lat: [null as number | null, [Validators.required]],
    lon: [null as number | null, [Validators.required]],
    radio: [500 as number | null, [Validators.required]],
  });

  readonly columns: TableColumn<Con05Recurso3dCercano>[] = [
    { key: 'id_anclaje', label: 'ID Anclaje', type: 'number', align: 'right' },
    { key: 'id_recurso_3d', label: 'Recurso 3D' },
    { key: 'nombre_hito', label: 'Hito' },
    { key: 'distancia_m', label: 'Distancia (m)', type: 'number', align: 'right' },
    { key: 'radio_activacion', label: 'Radio activación (m)', type: 'number', align: 'right' },
    { key: 'escala_visualizacion', label: 'Escala', type: 'number', align: 'right' },
    {
      key: 'activable',
      label: 'Activable ahora',
      type: 'boolean',
      trueLabel: 'Sí',
      falseLabel: 'No',
    },
  ];

  ngOnInit(): void {
    this.cargarHitos();
  }

  private async cargarHitos(): Promise<void> {
    try {
      const lista = await this.hitoService.listar();
      this.hitos.set(lista);
      if (lista.length > 0) {
        this.usarHito(lista[0]);
      }
    } catch (err) {
      this.notify.error(err);
    }
  }

  usarHito(hito: HitoVista): void {
    this.form.patchValue({
      lat: Number(hito.latitud),
      lon: Number(hito.longitud),
    });
  }

  async buscar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const v = this.form.getRawValue();
    this.loading.set(true);
    try {
      const res = await this.consultaService.con05Recursos3dCercanos(
        Number(v.lat),
        Number(v.lon),
        Number(v.radio),
      );
      this.resultados.set(res);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }
}
