# AguaFix Infra

Terraform crea la VPC, la EC2, el acceso SSH con EC2 Instance Connect, el bucket privado de fotos y los permisos AWS. En el arranque, la EC2 actualiza No-IP y levanta PostgreSQL, las migraciones, NestJS y Caddy con Docker Compose.

## Preparación

Usa Terraform 1.11 o superior, AWS CLI v2 y una cuenta AWS con acceso autorizado a la región elegida. En una cuenta AWS que ya tenga el proveedor OIDC de GitHub, pasa su ARN mediante `github_oidc_provider_arn`.

1. Confirma que el repositorio público de Docker Hub tiene `<usuario>/aguafix-api:latest` con la revisión que incorpora `/api/health`. Si hace falta publicar la primera imagen, ejecuta el workflow de `main` con `publish_only`.
2. Usa el hostname existente en No-IP y una clave DDNS dedicada a ese hostname. Ingresa el usuario y la contraseña de esa clave y el agente de actualización indicado por No-IP en `noip_user_agent`.
3. Copia `terraform.tfvars.example` a `terraform.tfvars` y completa los valores reales localmente. `ssh_public_key` recibe el contenido del archivo público. Conserva la clave privada en GitHub Secrets. La contraseña de PostgreSQL y el secreto de sesión deben ser aleatorios e independientes.
4. Ejecuta Terraform desde este repositorio.

```bash
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

`api_url` devuelve la raíz HTTP del dominio. `api_https_url` sirve para iniciar sesión y enviar reportes. `ssh_command` contiene el acceso por el túnel. La EC2 actualiza No-IP automáticamente después de arrancar y comprueba cambios de IP durante su operación.

## GitHub Actions

En el repositorio [AguaFixAPI](https://github.com/fpl81660/AguaFixAPI), usa los siguientes valores.

| Tipo | Nombre | Valor |
| --- | --- | --- |
| Secret | `DOCKER_USER` | Usuario o espacio de nombres en Docker Hub, igual a `docker_user` |
| Secret | `DOCKER_PASSWORD` | Token existente con permiso de publicación en Docker Hub |
| Secret | `EC2_HOST` | Hostname No-IP sin protocolo ni barra |
| Secret | `EC2_SSH_KEY` | Clave privada correspondiente al key pair |
| Secret | `EC2_KNOWN_HOSTS` | Línea verificada del host SSH con el alias `aguafix-ec2` |
| Variable | `AWS_REGION` | Valor del output `github_variables` |
| Variable | `AWS_DEPLOY_ROLE_ARN` | Valor del output `github_variables` |
| Variable | `EC2_ENDPOINT_ID` | Valor del output `github_variables` |
| Variable | `EC2_PRIVATE_IP` | Valor del output `github_variables` |

Obtén la huella pública SSH desde la salida de consola de la instancia consultada con AWS CLI o desde la sesión de administración de confianza. Si guardas la clave pública recibida al abrir el túnel por primera vez, compara su huella SHA256 con la de EC2 antes de aceptarla. Guarda la línea con el alias `aguafix-ec2`, seguida del tipo y la clave pública del host. El workflow verifica esa identidad en cada conexión.

Una vez configurado, cada push a `main` ejecuta las pruebas, publica la imagen, actualiza la EC2 por SSH y comprueba por HTTPS que la revisión desplegada coincide con el commit.

## Datos y configuración

PostgreSQL usa un volumen de Docker para conservar los datos durante los despliegues y reinicios. Respalda la base antes de reemplazar la EC2. Las fotos se guardan por separado en S3. Cada ciudadano accede a sus fotos autenticándose en la API.

El rol de la instancia recupera los secretos de SSM Parameter Store y el rol de GitHub Actions solo abre el túnel SSH al puerto 22 de esta instancia. PostgreSQL y el puerto 3000 quedan en la red interna de Compose. Para actualizar credenciales de correo, No-IP, el secreto de sesión o la lista municipal, incrementa `secret_version`, ejecuta Terraform y despliega de nuevo con GitHub Actions. Para rotar `db_password` en una base existente, cambia también la contraseña del rol de PostgreSQL durante el mantenimiento. Actualizar solo SSM no cambia la contraseña almacenada en el volumen.

## Evidencia

Incluye los nombres y matrículas de los cinco integrantes y las URLs de la API, Terraform, Docker Hub y No-IP. Graba `terraform apply` y los outputs. Después muestra un cambio en la API, el commit y push a `main`, Actions en verde, el nuevo tag `latest` en Docker Hub y el cambio servido desde No-IP. Con una cuenta de prueba ya existente, demuestra login, alta de un reporte con foto y consulta, y muestra el objeto de S3 y el correo recibido. Mantén fuera de la grabación los valores de `terraform.tfvars`, llaves, tokens y credenciales.
