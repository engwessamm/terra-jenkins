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
                    sh """
                        set -e
                        IMAGE="\${TF_IMAGE}:\${params.TF_IMAGE_TAG}"
                        docker pull "\${IMAGE}"
                        docker run --rm \
                            -e AWS_ACCESS_KEY_ID="\${AWS_ACCESS_KEY_ID}" \
                            -e AWS_SECRET_ACCESS_KEY="\${AWS_SECRET_ACCESS_KEY}" \
                            -e AWS_DEFAULT_REGION="\${AWS_DEFAULT_REGION}" \
                            -v "\$(pwd):/workspace" \
                            -w /workspace \
                            "\${IMAGE}" \
                            sh -c "
                                set -e
                                terraform -chdir=${TF_DIR} init -input=false
                                terraform -chdir=${TF_DIR} workspace select ${params.WORKSPACE} || terraform -chdir=${TF_DIR} workspace new ${params.WORKSPACE}
                                terraform -chdir=${TF_DIR} plan -input=false -out=tfplan-${params.WORKSPACE}
                            "
                    """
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
                    sh """
                        set -e
                        IMAGE="\${TF_IMAGE}:\${params.TF_IMAGE_TAG}"
                        docker pull "\${IMAGE}"
                        docker run --rm \
                            -e AWS_ACCESS_KEY_ID="\${AWS_ACCESS_KEY_ID}" \
                            -e AWS_SECRET_ACCESS_KEY="\${AWS_SECRET_ACCESS_KEY}" \
                            -e AWS_DEFAULT_REGION="\${AWS_DEFAULT_REGION}" \
                            -v "\$(pwd):/workspace" \
                            -w /workspace \
                            "\${IMAGE}" \
                            sh -c "
                                set -e
                                terraform -chdir=${TF_DIR} workspace select ${params.WORKSPACE}
                                terraform -chdir=${TF_DIR} apply -input=false -auto-approve tfplan-${params.WORKSPACE}
                                terraform -chdir=${TF_DIR} output
                            "
                    """
                }
            }
        }
    }

    post {
        success {
            echo "Pipeline succeeded on workspace '${params.WORKSPACE}'."
        }
        failure {
            echo "Pipeline failed on workspace '${params.WORKSPACE}'."
        }
    }
}
