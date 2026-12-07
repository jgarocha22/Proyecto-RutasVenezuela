import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatSelectModule } from '@angular/material/select';
import { CategoriaResumen, CategoriaService } from '../../core/services/categoria.service';
import { HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';

export interface CategoriaDialogData {
  mode: 'create' | 'edit';
  categoria?: CategoriaResumen;
  hitosDisponibles: HitoVista[];
}

@Component({
  selector: 'app-categoria-dialog',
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
      {{ data.mode === 'create' ? 'Nueva categoría' : 'Editar categoría' }}
    </h2>

    <form [formGroup]="form" (ngSubmit)="guardar()">
      <mat-dialog-content class="dialog-form">
        <mat-form-field appearance="outline">
          <mat-label>Nombre de la categoría</mat-label>
          <input matInput formControlName="nombre" placeholder="Ej. Patrimonio colonial" />
          @if (form.controls.nombre.hasError('required')) {
            <mat-error>El nombre es obligatorio</mat-error>
          }
        </mat-form-field>

        @if (data.mode === 'create') {
          <mat-form-field appearance="outline">
            <mat-label>Hitos asociados</mat-label>
            <mat-select formControlName="hitos" multiple>
              @for (h of data.hitosDisponibles; track h.id_hito) {
                <mat-option [value]="h.id_hito">
                  {{ h.nombre_hito }} ({{ h.nombre_estado }})
                </mat-option>
              }
            </mat-select>
            <mat-hint>
              Toda categoría debe nacer vinculada a al menos un hito (validado en PostgreSQL).
            </mat-hint>
          </mat-form-field>
        } @else {
          <p class="dialog-note">
            La función <code>fn_actualizar_categoria</code> solo modifica el nombre. Para cambiar
            los hitos de una categoría, edítalos desde el módulo de Hitos.
          </p>
        }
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
          <span>{{ data.mode === 'create' ? 'Crear categoría' : 'Guardar cambios' }}</span>
        </button>
      </mat-dialog-actions>
    </form>
  `,
  styles: [
    `
      .dialog-form {
        display: flex;
        flex-direction: column;
        gap: 16px;
        min-width: 380px;
        padding-top: 8px;
      }

      .dialog-note {
        margin: 0;
        padding: 10px 12px;
        border-radius: 8px;
        background: var(--rv-primary-soft);
        color: var(--rv-primary);
        font-size: 0.84rem;
        line-height: 1.45;
      }

      mat-dialog-actions button {
        display: inline-flex;
        align-items: center;
        gap: 6px;
      }

      @media (max-width: 480px) {
        .dialog-form {
          min-width: 0;
        }
      }
    `,
  ],
})
export class CategoriaDialogComponent {
  private readonly fb = inject(FormBuilder);
  private readonly categoriaService = inject(CategoriaService);
  private readonly notify = inject(NotificationService);
  readonly dialogRef = inject(MatDialogRef<CategoriaDialogComponent, boolean>);
  readonly data = inject<CategoriaDialogData>(MAT_DIALOG_DATA);

  readonly saving = signal(false);

  readonly form = this.fb.nonNullable.group({
    nombre: [this.data.categoria?.nombre ?? '', [Validators.required]],
    hitos: [[] as number[]],
  });

  async guardar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const { nombre, hitos } = this.form.getRawValue();
    this.saving.set(true);
    try {
      if (this.data.mode === 'create') {
        await this.categoriaService.crear(nombre.trim(), hitos);
        this.notify.success('Categoría creada correctamente.');
      } else if (this.data.categoria) {
        await this.categoriaService.actualizar(this.data.categoria.id_categoria, nombre.trim());
        this.notify.success('Categoría actualizada correctamente.');
      }
      this.dialogRef.close(true);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.saving.set(false);
    }
  }
}
