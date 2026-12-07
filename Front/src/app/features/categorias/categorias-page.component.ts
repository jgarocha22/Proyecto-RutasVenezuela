import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { CategoriaResumen, CategoriaService } from '../../core/services/categoria.service';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';
import { CategoriaDialogComponent } from './categoria-dialog.component';

@Component({
  selector: 'app-categorias-page',
  imports: [MatButtonModule, MatIconModule, DataTableComponent],
  templateUrl: './categorias-page.component.html',
  styleUrl: './categorias-page.component.scss',
})
export class CategoriasPageComponent implements OnInit {
  private readonly categoriaService = inject(CategoriaService);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly categorias = signal<CategoriaResumen[]>([]);
  readonly hitos = signal<HitoVista[]>([]);

  readonly columns: TableColumn<CategoriaResumen>[] = [
    { key: 'id_categoria', label: 'ID', type: 'number', align: 'right' },
    { key: 'nombre', label: 'Categoría' },
    { key: 'cantidad_hitos', label: 'Hitos asociados', type: 'number', align: 'right' },
    { key: 'hitos_nombres', label: 'Detalle de hitos' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const [cats, rels, hitos] = await Promise.all([
        this.categoriaService.listar(),
        this.categoriaService.listarRelacionesHitos(),
        this.hitoService.listar(),
      ]);

      this.hitos.set(hitos);

      const hitoNombrePorId = new Map<number, string>();
      for (const h of hitos) {
        hitoNombrePorId.set(h.id_hito, h.nombre_hito);
      }

      const resumen: CategoriaResumen[] = cats.map((cat) => {
        const idsHitos = rels
          .filter((r) => r.id_categoria === cat.id_categoria)
          .map((r) => r.id_hito);
        const nombres = idsHitos
          .map((id) => hitoNombrePorId.get(id))
          .filter((n): n is string => Boolean(n))
          .sort();

        return {
          ...cat,
          cantidad_hitos: idsHitos.length,
          hitos_nombres: nombres.length > 0 ? nombres.join(', ') : 'Sin hitos',
        };
      });

      this.categorias.set(resumen);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  abrirCrear(): void {
    const ref = this.dialog.open(CategoriaDialogComponent, {
      width: '480px',
      data: {
        mode: 'create',
        hitosDisponibles: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  abrirEditar(row: CategoriaResumen): void {
    const ref = this.dialog.open(CategoriaDialogComponent, {
      width: '460px',
      data: {
        mode: 'edit',
        categoria: row,
        hitosDisponibles: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  confirmarEliminar(row: CategoriaResumen): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '440px',
      data: {
        title: 'Eliminar categoría',
        message: `¿Deseas eliminar la categoría "${row.nombre}"?`,
        confirmText: 'Eliminar',
        cancelText: 'Cancelar',
        confirmColor: 'warn',
      },
    });

    ref.afterClosed().subscribe(async (ok) => {
      if (!ok) return;
      this.loading.set(true);
      try {
        await this.categoriaService.eliminar(row.id_categoria);
        this.notify.success('Categoría eliminada correctamente.');
        await this.cargar();
      } catch (err) {
        this.notify.error(err);
        this.loading.set(false);
      }
    });
  }
}
