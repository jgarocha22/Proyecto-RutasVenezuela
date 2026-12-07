import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { NotificationService } from '../../core/services/notification.service';
import { Territorio, TerritorioService } from '../../core/services/territorio.service';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';
import { TerritorioDialogComponent } from './territorio-dialog.component';

@Component({
  selector: 'app-territorio-page',
  imports: [MatButtonModule, MatIconModule, DataTableComponent],
  templateUrl: './territorio-page.component.html',
  styleUrl: './territorio-page.component.scss',
})
export class TerritorioPageComponent implements OnInit {
  private readonly territorioService = inject(TerritorioService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly territorios = signal<Territorio[]>([]);

  readonly totalEstados = computed(
    () => new Set(this.territorios().map((t) => t.nombre_estado)).size,
  );
  readonly totalMunicipios = computed(
    () => new Set(this.territorios().map((t) => `${t.nombre_estado}|${t.nombre_municipio}`)).size,
  );

  readonly columns: TableColumn<Territorio>[] = [
    { key: 'nombre_estado', label: 'Estado' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'nombre_parroquia', label: 'Parroquia' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const data = await this.territorioService.listar();
      this.territorios.set(data);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  abrirCrear(): void {
    const ref = this.dialog.open(TerritorioDialogComponent, {
      width: '460px',
      data: {
        mode: 'create',
        existentes: this.territorios(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  abrirEditar(row: Territorio): void {
    const ref = this.dialog.open(TerritorioDialogComponent, {
      width: '460px',
      data: {
        mode: 'edit',
        registro: row,
        existentes: this.territorios(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  confirmarEliminar(row: Territorio): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '440px',
      data: {
        title: 'Eliminar parroquia',
        message: `¿Deseas eliminar la parroquia "${row.nombre_parroquia}" (${row.nombre_municipio}, ${row.nombre_estado})?`,
        confirmText: 'Eliminar',
        cancelText: 'Cancelar',
        confirmColor: 'warn',
      },
    });

    ref.afterClosed().subscribe(async (ok) => {
      if (!ok) return;
      this.loading.set(true);
      try {
        await this.territorioService.eliminar(
          row.nombre_estado,
          row.nombre_municipio,
          row.nombre_parroquia,
        );
        this.notify.success('Parroquia eliminada correctamente.');
        await this.cargar();
      } catch (err) {
        this.notify.error(err);
        this.loading.set(false);
      }
    });
  }
}
