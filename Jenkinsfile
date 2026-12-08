pipeline {
    agent any

    parameters {
        choice(
            name: 'WORKSPACE',
            choices: ['dev', 'stg', 'prod'],
            description: 'Select Terraform workspace (dev, stg, prod)'
        )
        string(
            name: 'TF_IMAGE_TAG',
            defaultValue: 'latest',
            description: 'Tag for zenika/terraform-aws-cli image'
        )
    }

    environment {
        AWS_DEFAULT_REGION = 'us-east-1'
        TF_DIR = 'terraform'
        TF_IMAGE = 'zenika/terraform-aws-cli'
    }

    stages {
        stage('Terraform Init, Workspace & Plan') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-access-key-id',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        set -eu
                        IMAGE="${TF_IMAGE}:${TF_IMAGE_TAG}"
                        PLAN_FILE="tfplan-${WORKSPACE}"
                        CONTAINER_NAME="tf-plan-${BUILD_TAG}"

                        chmod -R u+rwX "${TF_DIR}" 2>/dev/null || true

                        docker pull "$IMAGE"
                        docker run -d --name "$CONTAINER_NAME" \
                            -e AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
                            -e AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
                            -e AWS_DEFAULT_REGION="$AWS_DEFAULT_REGION" \
                            -w /workspace \
                            "$IMAGE" \
                            sleep 3600

                        docker cp . "${CONTAINER_NAME}:/workspace"
                        docker exec -u 0 "$CONTAINER_NAME" chmod -R 777 /workspace
                        docker exec "$CONTAINER_NAME" sh -c "
                            set -eu
                            terraform -chdir=${TF_DIR} init -input=false
                            terraform -chdir=${TF_DIR} workspace select ${WORKSPACE} || terraform -chdir=${TF_DIR} workspace new ${WORKSPACE}
                            terraform -chdir=${TF_DIR} plan -input=false -out=${PLAN_FILE}
                        "
                        docker cp "${CONTAINER_NAME}:/workspace/${TF_DIR}/." "./${TF_DIR}/"
                        chmod -R u+rwX "${TF_DIR}" 2>/dev/null || true
                        docker rm -f "$CONTAINER_NAME"
                    '''
                }
            }
        }

        stage('Human Delivery Approval') {
            steps {
                input message: "Approve Terraform Apply (-auto-approve) for workspace '${params.WORKSPACE}'?", ok: "Proceed"
            }
        }

        stage('Terraform Apply (Auto-Approve)') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-access-key-id',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        set -eu
                        IMAGE="${TF_IMAGE}:${TF_IMAGE_TAG}"
                        PLAN_FILE="tfplan-${WORKSPACE}"
                        CONTAINER_NAME="tf-apply-${BUILD_TAG}"

                        chmod -R u+rwX "${TF_DIR}" 2>/dev/null || true

                        docker pull "$IMAGE"
                        docker run -d --name "$CONTAINER_NAME" \
                            -e AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
                            -e AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
                            -e AWS_DEFAULT_REGION="$AWS_DEFAULT_REGION" \
                            -w /workspace \
                            "$IMAGE" \
                            sleep 3600

                        docker cp . "${CONTAINER_NAME}:/workspace"
                        docker exec -u 0 "$CONTAINER_NAME" chmod -R 777 /workspace
                        docker exec "$CONTAINER_NAME" sh -c "
                            set -eu
                            terraform -chdir=${TF_DIR} init -input=false
                            terraform -chdir=${TF_DIR} workspace select ${WORKSPACE} || terraform -chdir=${TF_DIR} workspace new ${WORKSPACE}
                            terraform -chdir=${TF_DIR} apply -input=false -auto-approve ${PLAN_FILE}
                            terraform -chdir=${TF_DIR} output
                        "
                        docker cp "${CONTAINER_NAME}:/workspace/${TF_DIR}/." "./${TF_DIR}/"
                        chmod -R u+rwX "${TF_DIR}" 2>/dev/null || true
                        docker rm -f "$CONTAINER_NAME"
                    '''
                }
            }
        }
    }

    post {
        always {
            sh '''
                docker rm -f "tf-plan-${BUILD_TAG}" "tf-apply-${BUILD_TAG}" 2>/dev/null || true
                chmod -R u+rwX "${TF_DIR}" 2>/dev/null || true
            '''
        }
        success {
            echo "Pipeline succeeded on workspace '${params.WORKSPACE}'."
        }
        failure {
            echo "Pipeline failed on workspace '${params.WORKSPACE}'."
        }
    }
}
