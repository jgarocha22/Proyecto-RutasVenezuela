import { Injectable, inject } from '@angular/core';
import { MatSnackBar } from '@angular/material/snack-bar';

@Injectable({ providedIn: 'root' })
export class NotificationService {
  private readonly snackBar = inject(MatSnackBar);

  success(message: string): void {
    this.snackBar.open(message, 'Cerrar', {
      duration: 4000,
      horizontalPosition: 'end',
      verticalPosition: 'bottom',
      panelClass: ['rv-snackbar-success'],
    });
  }

  error(err: unknown, fallback = 'Ocurrió un error al comunicarse con la base de datos.'): void {
    const message = this.extractMessage(err, fallback);
    this.snackBar.open(message, 'Cerrar', {
      duration: 7000,
      horizontalPosition: 'end',
      verticalPosition: 'bottom',
      panelClass: ['rv-snackbar-error'],
    });
  }

  info(message: string): void {
    this.snackBar.open(message, 'Cerrar', {
      duration: 4000,
      horizontalPosition: 'end',
      verticalPosition: 'bottom',
      panelClass: ['rv-snackbar-info'],
    });
  }

  extractMessage(err: unknown, fallback = 'Ocurrió un error inesperado.'): string {
    if (err instanceof Error && err.message.trim().length > 0) {
      return err.message;
    }
    if (typeof err === 'string' && err.trim().length > 0) {
      return err;
    }
    if (err && typeof err === 'object' && 'message' in err) {
      const msg = (err as Record<string, unknown>)['message'];
      if (typeof msg === 'string' && msg.trim().length > 0) {
        return msg;
      }
    }
    return fallback;
  }
}
