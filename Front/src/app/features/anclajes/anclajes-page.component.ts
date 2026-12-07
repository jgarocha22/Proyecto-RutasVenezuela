import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { AnclajeService, AnclajeVista } from '../../core/services/anclaje.service';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';
import { AnclajeDialogComponent } from './anclaje-dialog.component';

@Component({
  selector: 'app-anclajes-page',
  imports: [MatButtonModule, MatIconModule, DataTableComponent],
  templateUrl: './anclajes-page.component.html',
  styleUrl: './anclajes-page.component.scss',
})
export class AnclajesPageComponent implements OnInit {
  private readonly anclajeService = inject(AnclajeService);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly anclajes = signal<AnclajeVista[]>([]);
  readonly hitos = signal<HitoVista[]>([]);

  readonly columns: TableColumn<AnclajeVista>[] = [
    { key: 'id_anclaje', label: 'ID', type: 'number', align: 'right' },
    { key: 'id_recurso_3d', label: 'Recurso 3D' },
    { key: 'nombre_hito', label: 'Hito turístico' },
    { key: 'latitud', label: 'Latitud', type: 'number', align: 'right' },
    { key: 'longitud', label: 'Longitud', type: 'number', align: 'right' },
    { key: 'radio_activacion', label: 'Radio (m)', type: 'number', align: 'right' },
    { key: 'escala_visualizacion', label: 'Escala', type: 'number', align: 'right' },
    { key: 'azimut', label: 'Azimut (°)', type: 'number', align: 'right' },
    { key: 'inclinacion', label: 'Inclinación (°)', type: 'number', align: 'right' },
    { key: 'rotacion', label: 'Rotación (°)', type: 'number', align: 'right' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const [anclajes, hitos] = await Promise.all([
        this.anclajeService.listar(),
        this.hitoService.listar(),
      ]);
      this.anclajes.set(anclajes);
      this.hitos.set(hitos);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  abrirCrear(): void {
    const ref = this.dialog.open(AnclajeDialogComponent, {
      width: '660px',
      maxWidth: '95vw',
      data: {
        mode: 'create',
        hitos: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  abrirEditar(row: AnclajeVista): void {
    const ref = this.dialog.open(AnclajeDialogComponent, {
      width: '660px',
      maxWidth: '95vw',
      data: {
        mode: 'edit',
        anclaje: row,
        hitos: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  confirmarEliminar(row: AnclajeVista): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '440px',
      data: {
        title: 'Eliminar punto de anclaje 3D',
        message: `¿Deseas eliminar el anclaje "${row.id_recurso_3d}" del hito "${row.nombre_hito}"?`,
        confirmText: 'Eliminar',
        cancelText: 'Cancelar',
        confirmColor: 'warn',
      },
    });

    ref.afterClosed().subscribe(async (ok) => {
      if (!ok) return;
      this.loading.set(true);
      try {
        await this.anclajeService.eliminar(row.id_anclaje);
        this.notify.success('Punto de anclaje eliminado correctamente.');
        await this.cargar();
      } catch (err) {
        this.notify.error(err);
        this.loading.set(false);
      }
    });
  }
}
