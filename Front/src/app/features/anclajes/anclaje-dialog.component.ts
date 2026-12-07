import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatSelectModule } from '@angular/material/select';
import { AnclajePayload, AnclajeService, AnclajeVista } from '../../core/services/anclaje.service';
import { HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';

export interface AnclajeDialogData {
  mode: 'create' | 'edit';
  anclaje?: AnclajeVista;
  hitos: HitoVista[];
}

@Component({
  selector: 'app-anclaje-dialog',
  imports: [
    ReactiveFormsModule,
    MatDialogModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatButtonModule,
    MatIconModule,
    MatProgressSpinnerModule,
  ],
  template: `
    <h2 mat-dialog-title>
      {{ data.mode === 'create' ? 'Nuevo punto de anclaje 3D' : 'Editar punto de anclaje 3D' }}
    </h2>

    <form [formGroup]="form" (ngSubmit)="guardar()">
      <mat-dialog-content class="dialog-content">
        <div class="form-grid">
          <mat-form-field appearance="outline">
            <mat-label>Hito asociado</mat-label>
            <mat-select formControlName="id_hito">
              @for (h of data.hitos; track h.id_hito) {
                <mat-option [value]="h.id_hito">
                  {{ h.nombre_hito }} ({{ h.nombre_estado }})
                </mat-option>
              }
            </mat-select>
            @if (form.controls.id_hito.hasError('required')) {
              <mat-error>Selecciona un hito</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>ID del recurso 3D</mat-label>
            <input matInput formControlName="id_recurso_3d" placeholder="Ej. rec-3d-mukumbari" />
            @if (form.controls.id_recurso_3d.hasError('required')) {
              <mat-error>El ID del recurso 3D es obligatorio</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Latitud</mat-label>
            <input matInput type="number" step="0.000001" formControlName="latitud" />
            @if (form.controls.latitud.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Longitud</mat-label>
            <input matInput type="number" step="0.000001" formControlName="longitud" />
            @if (form.controls.longitud.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Altitud sobre el suelo (m)</mat-label>
            <input matInput type="number" step="0.001" formControlName="altitud_suelo" />
            @if (form.controls.altitud_suelo.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Elevación del suelo (m)</mat-label>
            <input matInput type="number" step="0.001" formControlName="elevacion_suelo" />
            @if (form.controls.elevacion_suelo.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Radio de activación (m)</mat-label>
            <input matInput type="number" step="0.001" formControlName="radio_activacion" />
            @if (form.controls.radio_activacion.hasError('required')) {
              <mat-error>Obligatorio</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Escala de visualización</mat-label>
            <input matInput type="number" step="0.001" formControlName="escala_visualizacion" />
            @if (form.controls.escala_visualizacion.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Azimut (°)</mat-label>
            <input matInput type="number" step="0.001" formControlName="azimut" />
            <mat-hint>Rango en BD: [0, 360)</mat-hint>
            @if (form.controls.azimut.hasError('required')) {
              <mat-error>Obligatorio</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Inclinación (°)</mat-label>
            <input matInput type="number" step="0.001" formControlName="inclinacion" />
            <mat-hint>Rango en BD: [-90, 90]</mat-hint>
            @if (form.controls.inclinacion.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Rotación (°)</mat-label>
            <input matInput type="number" step="0.001" formControlName="rotacion" />
            <mat-hint>Rango en BD: [-180, 180]</mat-hint>
            @if (form.controls.rotacion.hasError('required')) {
              <mat-error>Obligatoria</mat-error>
            }
          </mat-form-field>
        </div>
      </mat-dialog-content>

      <mat-dialog-actions align="end">
        <button mat-button type="button" [disabled]="saving()" (click)="dialogRef.close(false)">
          Cancelar
        </button>
        <button mat-flat-button color="primary" type="submit" [disabled]="saving()">
          @if (saving()) {
            <mat-spinner diameter="18" />
          } @else {
            <mat-icon>save</mat-icon>
          }
          <span>{{ data.mode === 'create' ? 'Crear anclaje' : 'Guardar cambios' }}</span>
        </button>
      </mat-dialog-actions>
    </form>
  `,
  styles: [
    `
      .dialog-content {
        min-width: 580px;
        max-height: 75vh;
        padding-top: 8px;
      }

      .form-grid {
        display: grid;
        grid-template-columns: repeat(2, minmax(0, 1fr));
        gap: 14px;
      }

      mat-dialog-actions button {
        display: inline-flex;
        align-items: center;
        gap: 6px;
      }

      @media (max-width: 640px) {
        .dialog-content {
          min-width: 0;
        }

        .form-grid {
          grid-template-columns: 1fr;
        }
      }
    `,
  ],
})
export class AnclajeDialogComponent {
  private readonly fb = inject(FormBuilder);
  private readonly anclajeService = inject(AnclajeService);
  private readonly notify = inject(NotificationService);
  readonly dialogRef = inject(MatDialogRef<AnclajeDialogComponent, boolean>);
  readonly data = inject<AnclajeDialogData>(MAT_DIALOG_DATA);

  readonly saving = signal(false);

  readonly form = this.fb.group({
    id_hito: [this.data.anclaje?.id_hito ?? (null as number | null), [Validators.required]],
    id_recurso_3d: [this.data.anclaje?.id_recurso_3d ?? '', [Validators.required]],
    latitud: [this.data.anclaje?.latitud ?? (null as number | null), [Validators.required]],
    longitud: [this.data.anclaje?.longitud ?? (null as number | null), [Validators.required]],
    altitud_suelo: [
      this.data.anclaje?.altitud_suelo ?? (0 as number | null),
      [Validators.required],
    ],
    elevacion_suelo: [
      this.data.anclaje?.elevacion_suelo ?? (null as number | null),
      [Validators.required],
    ],
    radio_activacion: [
      this.data.anclaje?.radio_activacion ?? (50 as number | null),
      [Validators.required],
    ],
    escala_visualizacion: [
      this.data.anclaje?.escala_visualizacion ?? (1 as number | null),
      [Validators.required],
    ],
    azimut: [this.data.anclaje?.azimut ?? (0 as number | null), [Validators.required]],
    inclinacion: [this.data.anclaje?.inclinacion ?? (0 as number | null), [Validators.required]],
    rotacion: [this.data.anclaje?.rotacion ?? (0 as number | null), [Validators.required]],
  });

  async guardar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const v = this.form.getRawValue();
    const payload: AnclajePayload = {
      id_hito: Number(v.id_hito),
      id_recurso_3d: String(v.id_recurso_3d ?? '').trim(),
      latitud: Number(v.latitud),
      longitud: Number(v.longitud),
      altitud_suelo: Number(v.altitud_suelo),
      elevacion_suelo: Number(v.elevacion_suelo),
      radio_activacion: Number(v.radio_activacion),
      escala_visualizacion: Number(v.escala_visualizacion),
      azimut: Number(v.azimut),
      inclinacion: Number(v.inclinacion),
      rotacion: Number(v.rotacion),
    };

    this.saving.set(true);
    try {
      if (this.data.mode === 'create') {
        await this.anclajeService.crear(payload);
        this.notify.success('Punto de anclaje 3D creado correctamente.');
      } else if (this.data.anclaje) {
        await this.anclajeService.actualizar(this.data.anclaje.id_anclaje, payload);
        this.notify.success('Punto de anclaje 3D actualizado correctamente.');
      }
      this.dialogRef.close(true);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.saving.set(false);
    }
  }
}
